begin;
set local search_path = pg_catalog, public;
set local lock_timeout = '4s';
do $baseline$
begin
  if to_regclass('erp.purchase_return_recovery_receipts') is not null
     or to_regprocedure('erp.capture_purchase_return_recovery()') is not null
     or to_regprocedure('public.recover_purchase_return_drafts(bigint,uuid,bigint,integer)') is not null
     or exists (select 1 from pg_trigger where tgrelid='public.purchase_returns'::regclass
                and tgname='trg_n05_purchase_return_recovery')
     or not exists (
       select 1 from pg_proc p
       where p.oid=to_regprocedure('public.save_purchase_return_draft(bigint,jsonb,jsonb)')
         and p.proowner='postgres'::regrole and not p.prosecdef
         and p.proconfig=array['search_path=""']
         and p.proacl::text='{postgres=X/postgres,authenticated=X/postgres,service_role=X/postgres}'
         and md5(pg_get_functiondef(p.oid))='33cbab389f6034fd48a91a29bb82c485'
     )
     or not exists (
       select 1 from pg_trigger t where t.tgrelid='public.purchase_returns'::regclass
         and t.tgname='trg_actor' and t.tgenabled='O'
         and t.tgfoid=to_regprocedure('erp.set_created_by()')
         and md5(pg_get_functiondef(t.tgfoid))='c9329d0a68d683ab2c27656d6d42b360'
         and pg_get_triggerdef(t.oid)=$expected$CREATE TRIGGER trg_actor BEFORE INSERT ON public.purchase_returns FOR EACH ROW EXECUTE FUNCTION erp.set_created_by()$expected$
     )
     or not exists (
       select 1 from pg_index i where i.indexrelid=to_regclass('public.purchase_returns_draft_request_key')
         and i.indisvalid and i.indisunique
         and pg_get_indexdef(i.indexrelid)=$expected$CREATE UNIQUE INDEX purchase_returns_draft_request_key ON public.purchase_returns USING btree (draft_request_id)$expected$
     ) then
    raise exception '124 purchase return recovery baseline changed';
  end if;
end $baseline$;

create table erp.purchase_return_recovery_receipts (
  request_id uuid primary key,
  actor_id uuid not null,
  branch_id bigint not null,
  return_id bigint not null,
  return_uuid uuid not null
);
alter table erp.purchase_return_recovery_receipts enable row level security;
create index purchase_return_recovery_actor_branch_idx
  on erp.purchase_return_recovery_receipts(actor_id,branch_id,return_id desc);

create function erp.capture_purchase_return_recovery()
returns trigger language plpgsql security definer set search_path = '' as $capture$
declare
  v_actor uuid := auth.uid();
begin
  if v_actor is null or new.created_by is distinct from v_actor
     or new.status is distinct from 'DRAFT' or new.draft_request_id is null
     or not erp.has_permission('purchasing.return')
     or not erp.can_access_branch(new.branch_id,true)
     or not erp.can_access_warehouse(new.warehouse_id,true) then
    return new;
  end if;

  insert into erp.purchase_return_recovery_receipts(request_id,actor_id,branch_id,return_id,return_uuid)
  values(new.draft_request_id,v_actor,new.branch_id,new.id,new.uuid)
  on conflict (request_id) do nothing;
  if not found then
    perform erp.raise_err('ERP22','INVALID_STATE','Purchase return request cannot be reused',
      'PURCHASE_RETURN_RECOVERY_KEY_USED');
  end if;
  return new;
end $capture$;
revoke execute on function erp.capture_purchase_return_recovery() from public, anon, authenticated, service_role;
create trigger trg_n05_purchase_return_recovery after insert on public.purchase_returns
for each row execute function erp.capture_purchase_return_recovery();

create function public.recover_purchase_return_drafts(
  p_branch_id bigint, p_request_id uuid default null,
  p_before_id bigint default null, p_limit integer default 25
)
returns table(id bigint, request_id uuid, return_number text, purchase_invoice_id bigint,
              warehouse_id bigint, updated_at timestamptz)
language plpgsql stable security definer set search_path = '' as $recover$
declare
  v_actor uuid := auth.uid();
begin
  if v_actor is null then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Authenticated purchase return actor required');
  end if;
  perform erp.require_perm(array['purchasing.return']);
  perform erp.require_perm(array['costs.view']);
  if p_branch_id is null or p_branch_id < 1 or p_limit is null or p_limit not between 1 and 100
     or (p_before_id is not null and p_before_id < 1)
     or (p_before_id is not null and p_request_id is not null) then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid purchase return recovery scope or page');
  end if;
  perform erp.require_branch(p_branch_id);

  return query
    select r.id, receipt.request_id, r.return_number::text, r.purchase_invoice_id,
           r.warehouse_id, r.updated_at
    from erp.purchase_return_recovery_receipts receipt
    join public.purchase_returns r on r.id=receipt.return_id and r.uuid=receipt.return_uuid
      and r.created_by=receipt.actor_id and r.branch_id=receipt.branch_id
      and r.draft_request_id=receipt.request_id and r.status='DRAFT'
    join public.warehouses w on w.id=r.warehouse_id and w.is_active
      and (w.branch_id is null or w.branch_id=receipt.branch_id)
    where receipt.actor_id=v_actor and receipt.branch_id=p_branch_id
      and (p_request_id is null or receipt.request_id=p_request_id)
      and (p_before_id is null or receipt.return_id<p_before_id)
      and erp.can_access_warehouse(r.warehouse_id,true)
      and exists (select 1 from public.purchase_return_items i where i.purchase_return_id=r.id)
    order by receipt.return_id desc
    limit p_limit;
end $recover$;
revoke execute on function public.recover_purchase_return_drafts(bigint,uuid,bigint,integer) from public, anon, service_role;
grant execute on function public.recover_purchase_return_drafts(bigint,uuid,bigint,integer) to authenticated;

do $access$
begin
  if exists (
    select 1 from (values ('anon'),('authenticated'),('service_role')) as r(role_name)
    where has_table_privilege(r.role_name,'erp.purchase_return_recovery_receipts','SELECT,INSERT,UPDATE,DELETE,TRUNCATE,REFERENCES,TRIGGER')
       or has_any_column_privilege(r.role_name,'erp.purchase_return_recovery_receipts','SELECT,INSERT,UPDATE,REFERENCES')
       or has_function_privilege(r.role_name,'erp.capture_purchase_return_recovery()','EXECUTE')
  ) or has_function_privilege('anon','public.recover_purchase_return_drafts(bigint,uuid,bigint,integer)','EXECUTE')
    or has_function_privilege('service_role','public.recover_purchase_return_drafts(bigint,uuid,bigint,integer)','EXECUTE')
    or not has_function_privilege('authenticated','public.recover_purchase_return_drafts(bigint,uuid,bigint,integer)','EXECUTE') then
    raise exception '124 receipt or function privileges are unsafe';
  end if;
end $access$;
commit;
