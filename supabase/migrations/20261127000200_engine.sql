begin;
create function public.open_table(p_number text,p_token text) returns uuid language plpgsql security definer set search_path='' as $$
declare t uuid;s uuid;u uuid:=auth.uid();begin
if u is null or length(p_token)>128 then raise exception 'Invalid session';end if;
perform pg_advisory_xact_lock(hashtextextended(u::text,0));
select id into t from public.dining_tables where number=p_number and active and token_hash=encode(extensions.digest(p_token,'sha256'),'hex') for share;if t is null then raise exception 'Invalid table';end if;
update public.table_sessions set closed_at=now() where guest_id=u and closed_at is null and expires_at<=now();
select id into s from public.table_sessions where guest_id=u and table_id=t and closed_at is null;
if s is not null then return s;end if;
if (select count(*) from public.table_sessions where guest_id=u and created_at>now()-interval '1 hour')>=5 then raise exception 'Rate limit';end if;
insert into public.table_sessions(table_id,guest_id) values(t,u) returning id into s;return s;end$$;
create function public.checkout(p_session uuid,p_key uuid,p_name text,p_lines jsonb,p_pos_outlet uuid default null,p_table_label text default null) returns uuid language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();o uuid;c uuid;line jsonb;m record;g record;opt record;qty int;mods jsonb;added bigint;item uuid;line_total bigint;label text;existing record;body jsonb;chosen int;qty_dummy int;added_dummy bigint;begin
if u is null or p_key is null or p_name is null or length(trim(p_name)) not between 1 and 80 or jsonb_typeof(p_lines) is distinct from 'array' or jsonb_array_length(p_lines) not between 1 and 50 then raise exception 'Invalid checkout';end if;
body:=jsonb_build_object('session',p_session,'name',p_name,'lines',p_lines,'pos',p_pos_outlet,'table',p_table_label);
perform pg_advisory_xact_lock(hashtextextended(u::text,0));
select id,request_body into existing from public.orders where guest_id=u and idempotency_key=p_key;if found then if existing.request_body<>body then raise exception 'Idempotency conflict';end if;return existing.id;end if;
if (select count(*) from public.orders where guest_id=u and created_at>now()-interval '1 minute')>=5 then raise exception 'Rate limit';end if;
if p_pos_outlet is null then
select d.number into label from public.table_sessions s join public.dining_tables d on d.id=s.table_id where s.id=p_session and s.guest_id=u and s.closed_at is null and s.expires_at>now() and d.active for share of s,d;
if label is null then raise exception 'Invalid table session';end if;
else if not private.can_manage(p_pos_outlet) or p_session is not null then raise exception 'Forbidden';end if;label:=left(coalesce(nullif(trim(p_table_label),''),'Walk-in'),40);end if;
-- Stable lock order for stock and menu prices. Lock outlets first to serialize open/close changes.
perform 1 from public.outlets where id in (select mi.outlet_id from public.menu_items mi where mi.id in(select (x->>'item_id')::uuid from jsonb_array_elements(p_lines) x)) order by id for share;
perform 1 from public.menu_items where id in(select (x->>'item_id')::uuid from jsonb_array_elements(p_lines) x) order by id for update;
perform 1 from public.modifier_groups where item_id in(select (x->>'item_id')::uuid from jsonb_array_elements(p_lines) x) order by id for share;
perform 1 from public.modifier_options where item_id in(select (x->>'item_id')::uuid from jsonb_array_elements(p_lines) x) order by id for share;
insert into public.orders(guest_id,session_id,customer_name,table_label,source,idempotency_key,request_body) values(u,p_session,trim(p_name),label,case when p_pos_outlet is null then 'qr' else 'pos' end,p_key,body) returning id into o;
for line in select value from jsonb_array_elements(p_lines) loop
qty:=(line->>'quantity')::int;mods:=coalesce(line->'modifiers','[]'::jsonb);if qty is null or qty not between 1 and 50 or jsonb_typeof(mods) is distinct from 'array' or jsonb_array_length(mods)>30 or length(coalesce(line->>'note',''))>300 then raise exception 'Invalid item';end if;
select mi.*,mc.name as category_name into m from public.menu_items mi join public.menu_categories mc on mc.id=mi.category_id join public.outlets ot on ot.id=mi.outlet_id where mi.id=(line->>'item_id')::uuid and mi.active and ot.active and ot.is_open;
if not found or (p_pos_outlet is not null and m.outlet_id<>p_pos_outlet) or (m.stock is not null and m.stock<qty) then raise exception 'Menu unavailable';end if;
if (select count(distinct value) from jsonb_array_elements_text(mods))<>jsonb_array_length(mods) then raise exception 'Duplicate modifier';end if;
added:=0;chosen:=0;
for g in select * from public.modifier_groups where item_id=m.id loop
select count(*),coalesce(sum(price),0) into qty_dummy,added_dummy from public.modifier_options where group_id=g.id and active and id in(select value::uuid from jsonb_array_elements_text(mods));
if qty_dummy not between g.min_choices and g.max_choices then raise exception 'Invalid modifier count';end if;chosen:=chosen+qty_dummy;added:=added+added_dummy;
end loop;
if chosen<>jsonb_array_length(mods) then raise exception 'Invalid modifier';end if;
insert into public.outlet_orders(order_id,outlet_id,customer_name,table_label) values(o,m.outlet_id,trim(p_name),label) on conflict(order_id,outlet_id) do nothing;
select id into c from public.outlet_orders where order_id=o and outlet_id=m.outlet_id;
line_total:=(m.price::bigint+added)*qty;
insert into public.order_items(outlet_order_id,outlet_id,menu_item_id,name,category_name,price,quantity,note,total) values(c,m.outlet_id,m.id,m.name,m.category_name,m.price,qty,coalesce(line->>'note',''),line_total) returning id into item;
for opt in select name,price from public.modifier_options where item_id=m.id and active and id in(select value::uuid from jsonb_array_elements_text(mods)) loop insert into public.order_item_modifiers(order_item_id,name,price) values(item,opt.name,opt.price);end loop;
update public.outlet_orders set total=total+line_total where id=c;
if m.stock is not null then update public.menu_items set stock=stock-qty where id=m.id;insert into public.stock_movements(outlet_id,menu_item_id,delta,reason) values(m.outlet_id,m.id,-qty,'checkout');end if;
end loop;
update public.orders set total=(select sum(total) from public.outlet_orders where order_id=o) where id=o;
insert into public.order_status_history(outlet_order_id,status,actor) select id,'pending',u from public.outlet_orders where order_id=o;
insert into public.notifications(outlet_id,outlet_order_id) select outlet_id,id from public.outlet_orders where order_id=o;
return o;end$$;
create function public.transition_order(p_id uuid,p_status public.order_state,p_reason text default null) returns void language plpgsql security definer set search_path='' as $$declare c record; i record;begin
select * into c from public.outlet_orders where id=p_id for update;if not found or not private.can_manage(c.outlet_id) then raise exception 'Forbidden';end if;
if not ((c.status='pending' and p_status in ('accepted','rejected','cancelled')) or (c.status='accepted' and p_status in ('preparing','cancelled')) or (c.status='preparing' and p_status='ready') or (c.status='ready' and p_status='delivered') or (c.status='delivered' and p_status='completed')) then raise exception 'Invalid transition';end if;
if p_status in ('rejected','cancelled') then
if nullif(trim(p_reason),'') is null then raise exception 'Reason required';end if;
if exists(select 1 from public.payments where outlet_order_id=p_id) and (select coalesce(sum(case when kind='payment' then amount else -amount end),0) from public.payments where outlet_order_id=p_id)>0 then raise exception 'Refund before cancelling';end if;
for i in select menu_item_id,sum(quantity)::int as qty from public.order_items where outlet_order_id=p_id group by menu_item_id order by menu_item_id loop
update public.menu_items set stock=stock+i.qty where id=i.menu_item_id and stock is not null;
if found then insert into public.stock_movements(outlet_id,menu_item_id,delta,reason) values(c.outlet_id,i.menu_item_id,i.qty,'cancel');end if;end loop;end if;
update public.outlet_orders set status=p_status where id=p_id;insert into public.order_status_history(outlet_order_id,status,actor,reason) values(p_id,p_status,auth.uid(),p_reason);insert into public.audit_logs(actor,action,target,details) values(auth.uid(),'order_status',p_id,jsonb_build_object('from',c.status,'to',p_status,'reason',p_reason));end$$;
create function public.record_payment(p_id uuid,p_amount bigint,p_method text,p_kind text,p_request uuid,p_reason text default null) returns void language plpgsql security definer set search_path='' as $$declare c record; net bigint; old record;begin
select * into c from public.outlet_orders where id=p_id for update;if not found or not private.can_manage(c.outlet_id) then raise exception 'Forbidden';end if;
select * into old from public.payments where request_id=p_request;if found then if old.outlet_order_id=p_id and old.amount=p_amount and old.method=p_method and old.kind=p_kind then return;else raise exception 'Idempotency conflict';end if;end if;
select coalesce(sum(case when kind='payment' then amount else -amount end),0) into net from public.payments where outlet_order_id=p_id;
if p_amount is null or p_amount<=0 or p_kind not in ('payment','refund') or (p_kind='payment' and (c.status in ('cancelled','rejected') or net+p_amount>c.total)) or (p_kind='refund' and (p_amount>net or nullif(trim(p_reason),'') is null)) then raise exception 'Invalid payment';end if;
insert into public.payments(outlet_order_id,outlet_id,kind,method,amount,reason,actor,request_id) values(p_id,c.outlet_id,p_kind,p_method,p_amount,p_reason,auth.uid(),p_request);insert into public.audit_logs(actor,action,target,details) values(auth.uid(),p_kind,p_id,jsonb_build_object('amount',p_amount,'reason',p_reason));end$$;
create function public.payment_summary(p_id uuid) returns jsonb language plpgsql stable security definer set search_path='' as $$declare c record; paid bigint; refunded bigint;begin if not private.can_read_child(p_id) then raise exception 'Forbidden';end if;select * into c from public.outlet_orders where id=p_id;select coalesce(sum(amount) filter(where kind='payment'),0),coalesce(sum(amount) filter(where kind='refund'),0) into paid,refunded from public.payments where outlet_order_id=p_id;return jsonb_build_object('paid',paid,'refunded',refunded,'balance',case when c.status in ('cancelled','rejected') then 0 else c.total-paid+refunded end,'status',case when c.status in ('cancelled','rejected') then 'voided' when paid>0 and paid=refunded then 'refunded' when paid-refunded=c.total then 'paid' when paid-refunded>0 then 'partially_paid' else 'unpaid' end);end$$;
create function public.create_table(p_number text) returns text language plpgsql security definer set search_path='' as $$declare token text;begin if not private.is_admin() or length(trim(p_number)) not between 1 and 20 then raise exception 'Forbidden';end if;token:=encode(extensions.gen_random_bytes(32),'hex');insert into public.dining_tables(number,token_hash) values(trim(p_number),encode(extensions.digest(token,'sha256'),'hex'));return token;end$$;
create function public.adjust_stock(p_item uuid,p_delta int) returns void language plpgsql security definer set search_path='' as $$declare m record;begin select * into m from public.menu_items where id=p_item for update;if not found or not private.can_manage(m.outlet_id) or m.stock is null or p_delta is null or p_delta=0 or m.stock::bigint+p_delta not between 0 and 1000000 then raise exception 'Invalid stock adjustment';end if;update public.menu_items set stock=stock+p_delta where id=p_item;insert into public.stock_movements(outlet_id,menu_item_id,delta,reason) values(m.outlet_id,p_item,p_delta,'adjustment');end$$;
create function public.set_outlet_open(p_id uuid,p_open boolean) returns void language plpgsql security definer set search_path='' as $$begin if not private.can_manage(p_id) then raise exception 'Forbidden';end if;update public.outlets set is_open=p_open where id=p_id;end$$;
-- Broadcast invalidation only, never row contents.
create function private.broadcast_order() returns trigger language plpgsql security definer set search_path='' as $$declare c record;begin if tg_table_name='payments' then select * into c from public.outlet_orders where id=new.outlet_order_id;else c:=new;end if;perform realtime.send(jsonb_build_object('id',c.id),'changed','outlet:'||c.outlet_id,true);perform realtime.send(jsonb_build_object('id',c.id),'changed','order:'||c.order_id,true);perform realtime.send('{}'::jsonb,'changed','admin:operations',true);return new;end$$;
create trigger broadcast_child after insert or update on public.outlet_orders for each row execute function private.broadcast_order();create trigger broadcast_payment after insert on public.payments for each row execute function private.broadcast_order();
create policy boemi_receive on realtime.messages for select to authenticated using(extension='broadcast' and ( (realtime.topic()='admin:operations' and private.is_admin()) or exists(select 1 from public.outlets where 'outlet:'||id=realtime.topic() and private.can_manage(id)) or exists(select 1 from public.orders where 'order:'||id=realtime.topic() and private.owns_order(id))));
do $$declare f record;begin for f in select p.oid::regprocedure as signature from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and p.proname in ('open_table','checkout','transition_order','record_payment','payment_summary','create_table','adjust_stock','set_outlet_open') loop execute format('revoke all on function %s from public,anon',f.signature);execute format('grant execute on function %s to authenticated',f.signature);end loop;end$$;
commit;
