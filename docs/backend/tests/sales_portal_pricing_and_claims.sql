-- After 135. Synthetic inputs, production resolver and projection bodies in pg_temp.
begin;
create temp table price_lists(id bigint,currency_id bigint,is_active boolean,is_default boolean,merged_into_id bigint);
insert into price_lists values (1,erp.base_currency_id(),true,true,null);
create temp table product_variants(id bigint,product_id bigint,is_active boolean);
insert into product_variants values(1,1,true),(2,2,true),(3,3,true);
create temp table products(id bigint,status text);
insert into products values(1,'published'),(2,'published'),(3,'published');
create temp table variant_prices(id bigint,variant_id bigint,price_list_id bigint,amount numeric,
 currency_id bigint,valid_from timestamptz,valid_to timestamptz,price_source text);
insert into variant_prices values (1,1,1,10,erp.base_currency_id(),null,null,'manual');
create function pg_temp.pick_price_rule(bigint,bigint,timestamptz)
 returns table(rule_id bigint,calculation_method text,percentage numeric,cost_basis text,rounding_increment numeric)
 language sql as $$ select 7::bigint,'markup'::text,20::numeric,'fixture'::text,null::numeric where $1=2 $$;
create function pg_temp.resolve_cost_basis(bigint,timestamptz,text)
 returns numeric language sql as $$select 10::numeric$$;
create function pg_temp.fx_operational_conversion(bigint,bigint,timestamptz,bigint,text)
 returns jsonb language plpgsql as $$
begin
 if $2=-1 then raise sqlstate 'ERP15'; end if;
 return jsonb_build_object('rate',case when $1=$2 then 1 else 2 end);
end $$;
create function pg_temp.round_currency(numeric,bigint)
 returns numeric language sql as $$select round($1,2)$$;
create function pg_temp.portal_guard(bigint,text,boolean) returns void language plpgsql as $$begin end$$;
create temp table sales_carts(id bigint default 1,uuid uuid,branch_id bigint,currency_id bigint,
 price_list_id bigint,created_by uuid,customer_id bigint,status text default 'OPEN',note text,updated_at timestamptz);
create temp table sales_cart_items(cart_id bigint,variant_id bigint,quantity numeric,seen_unit_price numeric,note text);
create temp table customers(id bigint,party_id bigint,is_active boolean);
create temp table parties(id bigint,is_active boolean);
create function pg_temp.portal_cart_json(bigint) returns jsonb language sql as $$select '{}'::jsonb$$;
create temp table sales(id bigint default 1,uuid uuid,branch_id bigint,pos_session_id bigint,doc_status text);
create temp table pos_sessions(id bigint,status text);
insert into pos_sessions values(11,'OPEN'),(12,'OPEN');
create temp table pos_terminals(id bigint,branch_id bigint,default_warehouse_id bigint);
insert into pos_terminals values(1,1,1);
create temp table portal_order_counters(branch_id bigint,day date,last_no int,primary key(branch_id,day));
alter table sales_carts add column order_day date, add column order_no int, add column sent_at timestamptz,
 add column expires_at timestamptz, add column claimed_sale_uuid uuid, add column claimed_session_id bigint,
 add column claimed_at timestamptz, add column claimed_by uuid, add column return_reason text,
 add column sale_id bigint, add column cancel_reason text;
alter table sales_cart_items add column id bigint default 1;
create function pg_temp.portal_policy(bigint) returns jsonb language sql as $$select '{"values":{"order_expiry_hours":12}}'::jsonb$$;
create function pg_temp.portal_available(bigint,bigint,bigint default null) returns numeric language sql as $$select 3::numeric$$;
create function pg_temp.portal_cashier(bigint) returns pg_temp.pos_terminals language sql as $$select * from pg_temp.pos_terminals$$;
create function pg_temp.allowed_price_list_ids(bigint,bigint) returns setof bigint language sql as $$select 1::bigint$$;
create function pg_temp.portal_customer(bigint) returns jsonb language sql as $$select null::jsonb$$;
create function pg_temp.actor() returns uuid language sql as $$select current_setting('fixture.actor')::uuid$$;
do $setup$
declare n text; src text; k text;
begin
 foreach n in array array['erp.resolve_price_core','erp.resolve_price_result','erp.portal_quote',
  'erp.portal_compare','public.portal_save_cart','public.portal_send_cart','public.portal_claim_cart','erp.portal_unclaim','erp.portal_sale_sync','erp.portal_session_sync'] loop
  src:=replace(pg_get_functiondef(n::regproc),'public.','pg_temp.');
  src:=replace(src,'auth.uid()','pg_temp.actor()');
  src:=replace(src,'erp.portal_order_counters','pg_temp.portal_order_counters');
  foreach k in array array['resolve_price_core','resolve_price_result','portal_quote','portal_compare',
   'pick_price_rule','resolve_cost_basis','fx_operational_conversion','round_currency','portal_guard','portal_cart_json','portal_policy','portal_available','portal_cashier','allowed_price_list_ids','portal_customer','portal_unclaim','portal_sale_sync','portal_session_sync'] loop
   src:=replace(src,'erp.'||k||'(','pg_temp.'||k||'(');
  end loop;
  execute src;
 end loop;
end $setup$;

create temp table portal_sale_keys(
 sale_uuid uuid primary key,cart_uuid uuid, session_id bigint,branch_id bigint,retired boolean default false
);
do $setup$
declare n text;
begin
 foreach n in array array['erp.portal_key_transition','erp.portal_check_sale_key'] loop
  execute replace(replace(replace(pg_get_functiondef(n::regproc),'public.','pg_temp.'),
   'erp.portal_','pg_temp.portal_'),'pg_temp.portal_rule','erp.portal_rule');
 end loop;
end $setup$;
create trigger guard_cart before update of claimed_sale_uuid on pg_temp.sales_carts
 for each row when (old.claimed_sale_uuid is distinct from new.claimed_sale_uuid)
 execute function pg_temp.portal_key_transition();
create trigger guard_sale before insert or update of uuid,pos_session_id,branch_id,doc_status on pg_temp.sales
 for each row execute function pg_temp.portal_check_sale_key();
create trigger sync_sale after insert or delete or update of doc_status on pg_temp.sales
 for each row execute function pg_temp.portal_sale_sync();
create trigger sync_shift after update of status on pg_temp.pos_sessions for each row
 when (new.status='CLOSED') execute function pg_temp.portal_session_sync();
do $check$
declare c bigint:=erp.base_currency_id(); u uuid:=gen_random_uuid(); k uuid:=gen_random_uuid(); staff uuid:=gen_random_uuid(); j jsonb;
begin
 perform set_config('fixture.actor',staff::text,true);
 assert (select amount from pg_temp.portal_quote(1,1,c))=10;
 assert (select amount from pg_temp.portal_quote(2,1,c))=12;
 assert (select amount from pg_temp.portal_quote(3,1,c)) is null;
 perform pg_temp.portal_save_cart(1,u,'{}','[{"variant_id":1,"quantity":1,"seen_unit_price":999,"unit_price":999}]');
 assert (select seen_unit_price from pg_temp.sales_cart_items)=10;
 assert pg_temp.portal_compare(1,1,c,10,1)='{"price_compare":"SAME_CURRENCY","price_changed":false}'::jsonb;
 update pg_temp.variant_prices set amount=11;
 assert pg_temp.portal_compare(1,1,c,10,1)->>'price_changed'='true';
 assert pg_temp.portal_compare(1,1,-2,22,1)='{"price_compare":"CONVERTED","price_changed":false}'::jsonb;
 assert pg_temp.portal_compare(1,1,-1,22,1)='{"price_compare":"NO_RATE","price_changed":null}'::jsonb;
 assert pg_temp.portal_compare(3,1,c,10,1)='{"price_compare":"NO_PRICE","price_changed":null}'::jsonb;
 assert pg_temp.portal_compare(1,1,c,null,1)->'price_changed'='null'::jsonb;

 perform pg_temp.portal_send_cart(u);
 perform pg_temp.portal_send_cart(u);
 assert (select order_no=1 and status='SENT' from pg_temp.sales_carts);
 assert (select last_no=1 from pg_temp.portal_order_counters);
 perform set_config('fixture.actor',gen_random_uuid()::text,true);
 j:=pg_temp.portal_claim_cart(11,u,k,1);
 assert j#>>'{items,0,price_changed}'='true';
 assert j=pg_temp.portal_claim_cart(11,u,k,1);
 perform pg_temp.portal_unclaim(11,u,'size');
 assert (select status='RETURNED' and return_reason='size' from pg_temp.sales_carts);
 perform set_config('fixture.actor',staff::text,true);
 perform pg_temp.portal_save_cart(1,u,'{}','[{"variant_id":1,"quantity":1}]',(select updated_at from pg_temp.sales_carts));
 perform pg_temp.portal_send_cart(u);
 perform set_config('fixture.actor',gen_random_uuid()::text,true);
 k:=gen_random_uuid();
 perform pg_temp.portal_claim_cart(11,u,k,1);
 update pg_temp.pos_sessions set status='CLOSED' where id=11;
 assert (select status='SENT' from pg_temp.sales_carts);
 begin
  insert into pg_temp.sales(uuid,branch_id,pos_session_id,doc_status) values(k,1,11,'DRAFT');
  raise exception 'late save accepted';
 exception when sqlstate 'ERP22' then null;
 end;
 k:=gen_random_uuid();
 perform pg_temp.portal_claim_cart(12,u,k,1);
 insert into pg_temp.sales(uuid,branch_id,pos_session_id,doc_status) values(k,1,12,'DRAFT');
 begin
  perform pg_temp.portal_unclaim(12,u,null);
  raise exception 'released draft';
 exception when sqlstate 'ERP22' then null;
 end;
 begin
  perform pg_temp.portal_unclaim(12,u,'wrong size');
  raise exception 'returned draft';
 exception when sqlstate 'ERP22' then null;
 end;
 begin
  update pg_temp.pos_sessions set status='CLOSED' where id=12;
  raise exception 'closed shift with draft';
 exception when sqlstate 'ERP22' then null;
 end;
 begin
  perform pg_temp.portal_claim_cart(11,u,gen_random_uuid(),1);
  raise exception 'second claim accepted';
 exception when sqlstate 'ERP22' then null;
 end;
 -- Simulate the document state transition only. No accounting or payments.
 update pg_temp.sales set doc_status='POSTED' where uuid=k;
 assert (select status='CONVERTED' and sale_id=1 from pg_temp.sales_carts);
 assert (select count(*)=1 from pg_temp.sales where doc_status='POSTED');
end $check$;
select 'price checks passed' as result;
rollback;
