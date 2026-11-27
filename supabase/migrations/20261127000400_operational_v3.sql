-- Additive migration: old clients and existing orders remain usable.
alter table public.outlets add column if not exists qris_path text;
alter table public.outlet_orders add column if not exists requested_method text check (requested_method in ('cash','qris'));
alter table public.outlets add constraint outlet_qris_folder check(qris_path is null or split_part(qris_path,'/',1)=id::text);
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values('outlet-qris','outlet-qris',true,5242880,array['image/jpeg','image/png','image/webp']) on conflict(id) do nothing;
create policy boemi_qris_admin_insert on storage.objects for insert to authenticated with check(bucket_id='outlet-qris' and private.is_admin() and exists(select 1 from public.outlets o where o.id::text=(storage.foldername(storage.objects.name))[1]));
create function public.set_outlet_qris(p_id uuid,p_path text) returns void language plpgsql security definer set search_path='' as $$
begin
 if not private.is_admin() then raise exception 'Forbidden';end if;
 if p_path is not null and (split_part(p_path,'/',1)<>p_id::text or not exists(select 1 from storage.objects where bucket_id='outlet-qris' and name=p_path)) then raise exception 'Invalid QRIS path';end if;
 update public.outlets set qris_path=p_path where id=p_id;
 if not found then raise exception 'Invalid outlet';end if;
 insert into public.audit_logs(actor,action,target) values(auth.uid(),'outlet_qris_changed',p_id);
end $$;
-- Wrap the existing atomic checkout; its session, stock and pricing rules remain unchanged.
create function public.checkout_v2(p_session uuid,p_key uuid,p_name text,p_lines jsonb,p_pos_outlet uuid default null,p_table_label text default null,p_method text default null) returns uuid language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid(); old_id uuid; new_id uuid;
begin
 if u is null or p_key is null or (p_method is not null and p_method not in ('cash','qris')) or (p_pos_outlet is null and p_method is null) then raise exception 'Invalid checkout method'; end if;
 perform pg_advisory_xact_lock(hashtextextended(u::text,0));
 select id into old_id from public.orders where guest_id=u and idempotency_key=p_key;
 new_id:=public.checkout(p_session,p_key,p_name,p_lines,p_pos_outlet,p_table_label);
 if old_id is not null then
   if exists(select 1 from public.outlet_orders where order_id=new_id and requested_method is distinct from p_method) then raise exception 'Idempotency conflict';end if;
 else
   update public.outlet_orders set requested_method=p_method where order_id=new_id;
 end if;
 return new_id;
end $$;
-- Keep the original state machine. Forward jumps call each permitted transition in one transaction.
create function public.advance_order(p_id uuid,p_expected public.order_state,p_target public.order_state,p_reason text default null) returns void language plpgsql security definer set search_path='' as $$
declare c record; states public.order_state[]:=array['pending','accepted','preparing','ready','delivered','completed']::public.order_state[]; a int; b int; i int;
begin
 select * into c from public.outlet_orders where id=p_id for update;
 if not found or not private.can_manage(c.outlet_id) then raise exception 'Forbidden';end if;
 if p_expected is null or p_target is null or c.status<>p_expected then raise exception 'Stale status';end if;
 if p_target in ('cancelled','rejected') then perform public.transition_order(p_id,p_target,p_reason);return;end if;
 a:=array_position(states,c.status);b:=array_position(states,p_target);
 if a is null or b is null or b<=a then raise exception 'Invalid transition';end if;
 for i in a+1..b loop perform public.transition_order(p_id,states[i],case when b>a+1 then 'Bulk forward update to '||p_target::text else p_reason end);end loop;
end $$;
revoke all on function public.checkout_v2(uuid,uuid,text,jsonb,uuid,text,text),public.advance_order(uuid,public.order_state,public.order_state,text),public.set_outlet_qris(uuid,text) from public,anon;
grant execute on function public.checkout_v2(uuid,uuid,text,jsonb,uuid,text,text),public.advance_order(uuid,public.order_state,public.order_state,text),public.set_outlet_qris(uuid,text) to authenticated;
-- Preserve the previously deployed photo-upload hotfix when setting up a fresh environment.
alter policy boemi_photo_insert on storage.objects to authenticated with check(storage.objects.bucket_id='menu-photos' and exists(select 1 from public.outlets o where o.id::text=(storage.foldername(storage.objects.name))[1] and private.can_manage(o.id)));
