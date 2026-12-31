-- After 135, in an isolated database
begin;
do $test$
begin
 if exists(select from pg_proc where proname like 'portal_%' and
 (has_function_privilege('anon',oid,'execute') or
 (pronamespace='erp'::regnamespace and has_function_privilege('authenticated',oid,'execute'))))
 then raise exception 'unexpected execute'; end if;
 if exists(select from pg_class where oid in ('public.sales_carts'::regclass,
 'public.sales_cart_items'::regclass,'erp.portal_sale_keys'::regclass)
 and (not relrowsecurity or has_table_privilege('authenticated',oid,'select,insert,update,delete')
 or has_table_privilege('anon',oid,'select,insert,update,delete'))) then raise exception 'unexpected access'; end if;
 assert erp.portal_compare(null,null,null,null,null)='{"price_compare":"NO_PRICE","price_changed":null}'::jsonb;
 assert erp.portal_stock('{"mode":"hidden"}',9)='{"mode":"hidden"}'::jsonb;
 assert erp.portal_stock('{"mode":"level","low_stock_threshold":3}',2)='{"mode":"level","level":"low"}'::jsonb;
end $test$;
rollback;

-- Temporary trigger fixtures, independent of production documents
begin;
create temporary table carts(uuid uuid,branch_id bigint,claimed_session_id bigint,status text,claimed_sale_uuid uuid);
create temporary table docs(uuid uuid,branch_id bigint,pos_session_id bigint,doc_status text);

-- Remember retired identities even when a delayed client retries an INSERT.
create temporary table pg_temp.portal_sale_keys(
 sale_uuid uuid primary key, cart_uuid uuid not null, session_id bigint not null,
 branch_id bigint not null, retired boolean not null default false
);
alter table pg_temp.portal_sale_keys enable row level security;
revoke all on pg_temp.portal_sale_keys from public,anon,authenticated;
lock table pg_temp.carts in share row exclusive mode;
insert into pg_temp.portal_sale_keys(sale_uuid,cart_uuid,session_id,branch_id)
 select claimed_sale_uuid,uuid,claimed_session_id,branch_id from pg_temp.carts
 where claimed_sale_uuid is not null;

create function pg_temp.portal_key_transition() returns trigger
language plpgsql security definer set search_path='' as $$
declare k uuid:=coalesce(old.claimed_sale_uuid,new.claimed_sale_uuid);
begin
 -- POS takes session -> pos-sale -> sale -> cart. Never wait in reverse order.
 if not pg_try_advisory_xact_lock(hashtextextended('pos-sale:'||k::text,0)) then
  perform erp.portal_rule('SALE_BUSY');
 end if;
 if old.claimed_sale_uuid is null then
  if exists(select from pg_temp.docs where uuid=k) then perform erp.portal_rule('SALE_UUID_IN_USE'); end if;
  insert into pg_temp.portal_sale_keys values(k,new.uuid,new.claimed_session_id,new.branch_id,false)
   on conflict do nothing;
  if not found then perform erp.portal_rule('SALE_UUID_IN_USE'); end if;
 else
  if new.claimed_sale_uuid is not null or exists(
   select from pg_temp.docs where uuid=k and doc_status is distinct from 'CANCELLED'
  ) then perform erp.portal_rule('SALE_STILL_LINKED'); end if;
  update pg_temp.portal_sale_keys set retired=true where sale_uuid=k and cart_uuid=old.uuid;
  if not found then perform erp.portal_rule('SALE_KEY_MISSING'); end if;
 end if;
 return new;
end $$;

create function pg_temp.portal_check_sale_key() returns trigger
language plpgsql security definer set search_path='' as $$
declare k pg_temp.portal_sale_keys;
begin
 if tg_op='UPDATE' and old.uuid is distinct from new.uuid and
    exists(select from pg_temp.portal_sale_keys where sale_uuid=old.uuid) then
  perform erp.portal_rule('SALE_UUID_IN_USE');
 end if;
 if new.uuid is null then return new; end if;
 if tg_op='INSERT' or new.uuid is distinct from old.uuid then
  if not pg_try_advisory_xact_lock(hashtextextended('pos-sale:'||new.uuid::text,0)) then
   perform erp.portal_rule('SALE_BUSY');
  end if;
 end if;
 select * into k from pg_temp.portal_sale_keys where sale_uuid=new.uuid;
 if found and (k.retired or k.session_id is distinct from new.pos_session_id
    or k.branch_id is distinct from new.branch_id) then
  perform erp.portal_rule('SALE_KEY_INVALID');
 end if;
 return new;
end $$;
revoke all on function pg_temp.portal_key_transition(),pg_temp.portal_check_sale_key() from public,anon,authenticated;
create trigger trg_portal_key_transition before update of claimed_sale_uuid on pg_temp.carts
 for each row when (old.claimed_sale_uuid is distinct from new.claimed_sale_uuid)
 execute function pg_temp.portal_key_transition();
create trigger trg_portal_check_sale_key before insert or update of uuid,pos_session_id,branch_id,doc_status on pg_temp.docs
 for each row execute function pg_temp.portal_check_sale_key();
insert into pg_temp.carts(uuid,branch_id,claimed_session_id,status)
 values ('00000000-0000-0000-0000-000000000001',1,11,'SENT');
do $test$
declare k uuid:=gen_random_uuid(); u uuid:='00000000-0000-0000-0000-000000000001'; d text;
begin
 update pg_temp.carts set claimed_sale_uuid=k,status='CLAIMED' where uuid=u;
 insert into pg_temp.docs(uuid,branch_id,pos_session_id,doc_status) values(k,1,11,'DRAFT');
 foreach d in array array['SENT','RETURNED'] loop
  begin
   update pg_temp.carts set claimed_sale_uuid=null,status=d where uuid=u;
   raise exception 'unlinked draft';
  exception when sqlstate 'ERP22' then null;
  end;
 end loop;
 update pg_temp.docs set doc_status='CANCELLED' where uuid=k;
 update pg_temp.carts set claimed_sale_uuid=null,status='SENT' where uuid=u;
 begin
  update pg_temp.docs set doc_status='POSTED' where uuid=k;
  raise exception 'retired draft posted';
 exception when sqlstate 'ERP22' then null;
 end;
 k:=gen_random_uuid();
 update pg_temp.carts set claimed_sale_uuid=k,status='CLAIMED' where uuid=u;
 update pg_temp.carts set claimed_sale_uuid=null,status='RETURNED' where uuid=u;
 begin
  insert into pg_temp.docs(uuid,branch_id,pos_session_id,doc_status) values(k,1,11,'DRAFT');
  raise exception 'delayed save accepted';
 exception when sqlstate 'ERP22' then null;
 end;
end $test$;
select count(*) as retired from pg_temp.portal_sale_keys where retired;
rollback;
