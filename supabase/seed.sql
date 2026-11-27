-- DEVELOPMENT ONLY. Do not run on production.
insert into public.menu_categories(outlet_id,name) select id,'Menu contoh' from public.outlets on conflict do nothing;
insert into public.menu_items(outlet_id,category_id,name,price,stock,description) select o.id,c.id,'DEMO — '||o.name,15000,50,'Data contoh pengembangan' from public.outlets o join public.menu_categories c on c.outlet_id=o.id where c.name='Menu contoh' and not exists(select 1 from public.menu_items m where m.category_id=c.id);
