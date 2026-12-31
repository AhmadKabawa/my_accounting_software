-- Disposable empty PostgreSQL only. No Supabase connection or persistent changes.
\set ON_ERROR_STOP on
begin;
create role anon;
create role authenticated;
create schema auth;
create schema erp;
create function auth.uid() returns uuid language sql as $$select '00000000-0000-0000-0000-000000000001'::uuid$$;
create function erp.has_permission(text) returns boolean language sql as $$select $1='inventory.view' and current_setting('fixture.read')='yes' or $1='warehouse.central.access' and current_setting('fixture.central')='yes'$$;
create function erp.can_access_branch(bigint) returns boolean language sql as $$select $1 in (1,2)$$;
create function erp.can_access_warehouse(bigint) returns boolean language sql as $$select $1<>9$$;
create table warehouses(id bigint,branch_id bigint,name text,warehouse_type text,is_active boolean,is_sellable boolean);
insert into warehouses values (1,1,'A','GENERAL',true,true),(2,1,'B','SHOP_FLOOR',true,true),(3,1,'C','DAMAGED',true,false),(4,null,'D','CENTRAL',true,true),(5,2,'E','GENERAL',true,true),(9,1,'Hidden','GENERAL',true,true);
create table product_images(product_id bigint,image_url text,is_primary boolean);
create table products(id bigint,name text);
insert into products values(1,'Boot'),(2,'Ball'),(3,'Bag'),(4,'Gloves'),(5,'Unranged');
create table units(id bigint,name text);
insert into units values(1,'pair'),(2,'pcs');
create table product_variants(id bigint,product_id bigint,unit_id bigint,variant_name text,sku text);
insert into product_variants values(1,1,1,'red','A'),(2,1,1,'blue','B'),(3,2,2,'green','C'),(4,3,2,'white','D'),(5,4,1,'black','E'),(6,1,2,'sample','F'),(7,5,1,'other','G');
create table balances(warehouse_id bigint,variant_id bigint,on_hand numeric,reserved numeric);
insert into balances values(1,1,5,5),(1,2,3,0),(2,2,8,2),(2,3,1,1),(3,4,4,0),(9,5,60,0);
create view v_stock_available as select warehouse_id,product_id,name product_name,on_hand-reserved quantity_available,on_hand quantity_on_hand from balances b join product_variants v on v.id=b.variant_id join products p on p.id=v.product_id;
create table defaults(product_id bigint,warehouse_id bigint,unit_id bigint,min_quantity numeric);
insert into defaults values(1,1,1,4),(4,1,1,0);
create table overrides(variant_id bigint,warehouse_id bigint,min_quantity numeric);
insert into overrides values(2,1,2);
create view v_effective_reorder_levels as
  select * from overrides union all
  select v.id,d.warehouse_id,d.min_quantity from defaults d join product_variants v using(product_id,unit_id)
  where not exists(select from overrides o where o.variant_id=v.id and o.warehouse_id=d.warehouse_id);
create view v_reorder_levels as select e.*,v.product_id,v.variant_name,v.sku,p.name product_name,
  coalesce(on_hand-reserved,0) quantity_available,coalesce(on_hand-reserved,0)<=min_quantity below_min,
  greatest(min_quantity-coalesce(on_hand-reserved,0),0) shortage
  from v_effective_reorder_levels e left join balances using(warehouse_id,variant_id)
  join product_variants v on v.id=e.variant_id join products p on p.id=v.product_id;
create table stock_transfers(id bigint,transfer_number text,status text,from_warehouse_id bigint,to_warehouse_id bigint,shipped_at timestamptz,approved_at timestamptz,requested_at timestamptz);
insert into stock_transfers values(1,'T1','IN_TRANSIT',1,2),(2,'T2','IN_TRANSIT',1,9),(3,'T3','DRAFT',2,1);
create table stock_transfer_items(transfer_id bigint,variant_id bigint);
insert into stock_transfer_items values(1,1),(1,2);
create table stock_adjustments(id bigint,warehouse_id bigint,adjustment_number text,adjustment_date timestamptz,status text);
insert into stock_adjustments values(1,1,'A',now(),'DRAFT'),(2,2,'B',now(),'POSTED');
create table stock_movements(id bigint,warehouse_id bigint,variant_id bigint,direction text,quantity numeric,reference_type text,reference_id bigint,movement_date timestamptz,movement_type text,unit_cost numeric);
insert into stock_movements values(1,1,2,'IN',2,'TRANSFER',1,now(),'TRANSFER_IN',222);
grant usage on schema auth,erp to authenticated;
grant select on all tables in schema public to authenticated;
\ir ../../docs/backend/pending_migrations/150_inventory_dashboard.sql
set local role authenticated;
set local fixture.read='yes';
set local fixture.central='no';
do $$
declare q jsonb := '{"branch_id":1,"warehouse_ids":[1,2,3],"section":"stock","limit":1}';
 r jsonb; k text; n int;
begin
 r:=get_inventory_dashboard(q);
 assert r @> '{"available":1,"depleted":2,"damaged":1,"low":2}';
 assert r#>>'{rows,0,variant_id}'='1';
 foreach k in array array['available','depleted','damaged','low','transit','incoming','outgoing'] loop
   n:=case when k in ('low','depleted') then 2 else 1 end;
   for i in 0..n loop
     r:=get_inventory_dashboard(q||jsonb_build_object('metric',k,'offset',i,'section',case when k in ('transit','incoming','outgoing') then 'transfers' else 'stock' end));
     assert (r->>'total')::int=n;
     assert jsonb_array_length(r->'rows')=(case when i<n then 1 else 0 end);
     if i<n then
       case k
         when 'available' then assert (r#>>'{rows,0,product_id}')::int=1;
         when 'depleted' then assert (r#>>'{rows,0,product_id}')::int=(array[2,4])[i+1];
         when 'damaged' then assert (r#>>'{rows,0,product_id}')::int=3;
         when 'low' then assert (r#>>'{rows,0,variant_id}')::int=(array[1,5])[i+1];
         else assert (r#>>'{rows,0,id}')::int=1;
       end case;
     end if;
   end loop;
 end loop;
 assert get_inventory_dashboard(q||'{"section":"transfers"}') @> '{"transit":1,"total":2}';
 assert get_inventory_dashboard(q||'{"section":"drafts"}')#>>'{rows,0,id}'='1';
 r:=get_inventory_dashboard(q||jsonb_build_object('section','activity','from',now()-interval '1 hour','until',now()+interval '1 hour'));
 assert r#>>'{rows,0,unit_name}'='pair' and r::text not like '%cost%';
 foreach k in array array['[]','[9]','[1,9]','[5]','[4]'] loop
   begin
     perform get_inventory_dashboard(q||jsonb_build_object('warehouse_ids',k::jsonb));
     raise exception 'unauthorized scope';
   exception when insufficient_privilege then null;
   end;
 end loop;
 perform set_config('fixture.central','yes',true);
 assert get_inventory_dashboard(q||'{"warehouse_ids":[4]}') @> '{"available":0}';
 perform set_config('fixture.read','no',true);
 begin
   perform get_inventory_dashboard(q);
   raise exception 'read was not denied';
 exception when insufficient_privilege then null;
 end;
end $$;
reset role;
\ir ../../docs/backend/pending_migrations/150_inventory_dashboard_rollback.sql
rollback;
