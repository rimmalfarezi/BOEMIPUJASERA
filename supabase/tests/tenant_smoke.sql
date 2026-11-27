-- STAGING ONLY. Requires provisioning 5 accounts and development seed first.
-- Transaction is rolled back, but identity sequences can advance.
begin;
create temporary table boemi_fixture as select m.user_id,m.outlet_id,o.slug from public.outlet_members m join public.outlets o on o.id=m.outlet_id;
grant select on boemi_fixture to authenticated;
create temporary table boemi_menu_fixture as select id,outlet_id from public.menu_items where active;
grant select on boemi_menu_fixture to authenticated;
set local role authenticated;
do $$declare a record;b record; item_a uuid; item_b uuid; k uuid:=gen_random_uuid(); id_a uuid; child_a uuid; before_count int;begin
select * into strict a from boemi_fixture where slug='kedai-nini';select * into strict b from boemi_fixture where slug='seblak-zeus';select id into item_a from boemi_menu_fixture where outlet_id=a.outlet_id limit 1;select id into item_b from boemi_menu_fixture where outlet_id=b.outlet_id limit 1;
if item_a is null or item_b is null then raise exception 'Missing seed';end if;
perform set_config('request.jwt.claims',jsonb_build_object('sub',a.user_id,'role','authenticated')::text,true);
id_a:=public.checkout(null,k,'Staging test',jsonb_build_array(jsonb_build_object('item_id',item_a,'quantity',1,'modifiers','[]'::jsonb,'note','')),a.outlet_id,'Walk-in');
if id_a is distinct from public.checkout(null,k,'Staging test',jsonb_build_array(jsonb_build_object('item_id',item_a,'quantity',1,'modifiers','[]'::jsonb,'note','')),a.outlet_id,'Walk-in') then raise exception 'Idempotency failure';end if;
select id into strict child_a from public.outlet_orders where order_id=id_a;
begin perform public.checkout(null,gen_random_uuid(),'Staging test',jsonb_build_array(jsonb_build_object('item_id',item_b,'quantity',1)),a.outlet_id,'Walk-in');raise exception 'ASSERT unauthorized checkout accepted';exception when others then if sqlerrm like 'ASSERT%' then raise;end if;end;
perform set_config('request.jwt.claims',jsonb_build_object('sub',b.user_id,'role','authenticated')::text,true);
select count(*) into before_count from public.outlet_orders where id=child_a;if before_count<>0 then raise exception 'Cross-tenant read';end if;
begin perform public.transition_order(child_a,'accepted',null);raise exception 'ASSERT cross tenant status accepted';exception when others then if sqlerrm like 'ASSERT%' then raise;end if;end;
begin perform public.record_payment(child_a,1,'cash','payment',gen_random_uuid(),null);raise exception 'ASSERT cross tenant payment accepted';exception when others then if sqlerrm like 'ASSERT%' then raise;end if;end;
raise notice 'Staging tenant checkout, idempotency, and isolation assertions passed';end$$;
rollback;
