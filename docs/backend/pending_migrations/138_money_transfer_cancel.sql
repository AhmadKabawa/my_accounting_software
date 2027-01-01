-- Pending migration. Run as one transaction after reviewing the target ledger.
set local search_path = pg_catalog, public;
set local lock_timeout = '4s';
do $guard$
begin
  if not exists (select 1 from supabase_migrations.schema_migrations
       where version='20261230191015' and name='131_pos_favorites_before_pagination')
     or exists (select 1 from supabase_migrations.schema_migrations
       where version>'20261230191015' and name not in ('132_portal_settings', '133_portal_catalog', '134_portal_carts', '135_portal_hardening', '136_b70_purchase_invoice_once', '137_owner_reason_guard'))
     or not exists (select 1 from supabase_migrations.schema_migrations
       where version='20261230190833' and name='125_money_transfer_draft_receipt'
         and cardinality(statements)=1 and md5(statements[1])='45707c5e1e2931f734fcd13da11685fa')
     or current_user <> 'postgres'
     or to_regclass('erp.money_transfer_cancel_receipts') is not null
     or exists (select 1 from pg_proc where pronamespace='public'::regnamespace and proname='cancel_money_transfer_draft')
     or not exists (select 1 from pg_class where oid='public.money_transfers'::regclass and relrowsecurity)
     or md5(pg_get_functiondef('public.post_money_transfer(bigint)'::regprocedure)) <> 'ab82e4b1e9547a1dfc0a75c00f1caa53'
     or md5(pg_get_functiondef('public.reverse_money_transfer(bigint,text)'::regprocedure)) <> 'f8af27ac6146c51451dc20897dfdc9dc'
     or md5(pg_get_functiondef('erp.can_access_branch(bigint,boolean)'::regprocedure)) <> 'bc694a87399cf14f640ed9c4044d66a0'
     or md5(pg_get_functiondef('erp.require_perm(text[])'::regprocedure)) <> '8012ddd173b4f9bf775c63c91bf461ba'
     or md5((select string_agg(pg_get_triggerdef(t.oid)||':'||t.tgenabled::text||':'||md5(pg_get_functiondef(t.tgfoid)),chr(10) order by t.tgname)
          from pg_trigger t where t.tgrelid='public.money_transfers'::regclass and not t.tgisinternal))
          is distinct from 'aa4a03c9b8cba67bedf430e9a33db5bd'
     or md5((select string_agg(conname||':'||pg_get_constraintdef(oid),chr(10) order by conname)
          from pg_constraint where conrelid='public.money_transfers'::regclass))
          is distinct from 'cf4db10cc6849527857e731f36b3662b'
     or md5((select string_agg(row_to_json(p)::text,chr(10) order by policyname)
          from pg_policies p where schemaname='public' and tablename='money_transfers'))
          is distinct from 'dfbd23b986795fbd766a757385f93d42' then
    raise exception 'T-B2 cancellation baseline changed';
  end if;
end $guard$;

-- Applies to old and new rows. Do not let a PATCH move a view-only
-- transfer into operating scope or change its status outside the RPC.
create policy money_transfer_draft_update_only on public.money_transfers
  as restrictive for update to authenticated using (
    status='DRAFT'
    and exists (select 1 from public.financial_accounts a where a.id=money_transfers.from_account_id
      and (a.branch_id is null or erp.can_access_branch(a.branch_id,true)))
    and exists (select 1 from public.financial_accounts a where a.id=money_transfers.to_account_id
      and (a.branch_id is null or erp.can_access_branch(a.branch_id,true)))
  );

create table erp.money_transfer_cancel_receipts (
  actor_id uuid not null,
  request_id uuid not null,
  transfer_id bigint not null unique,
  transfer_uuid uuid not null,
  expected_updated_at timestamptz not null,
  primary key (actor_id,request_id)
);
alter table erp.money_transfer_cancel_receipts enable row level security;

create function public.cancel_money_transfer_draft(
  p_request_id uuid, p_transfer_id bigint, p_transfer_uuid uuid, p_expected_updated_at timestamptz
) returns jsonb language plpgsql security definer set search_path = '' as $cancel$
declare
  actor uuid := auth.uid();
  draft public.money_transfers%rowtype;
  prior erp.money_transfer_cancel_receipts%rowtype;
  account_count integer;
  replayed boolean;
begin
  if actor is null then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Authenticated transfer actor required');
  end if;
  perform erp.require_perm(array['finance.manage']);
  if p_request_id is null or p_transfer_id is null or p_transfer_id < 1 or p_transfer_uuid is null
     or p_expected_updated_at is null or not isfinite(p_expected_updated_at) then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid cancellation identity','TRANSFER_CANCEL_INPUT');
  end if;
  perform pg_advisory_xact_lock(hashtextextended(actor::text||':transfer-cancel:'||p_request_id::text,0));

  -- Use the same row lock as post_money_transfer. Filter scope before locking
  -- and recheck both accounts under row locks after a competing writer exits.
  select d.* into draft from public.money_transfers d
    where d.id=p_transfer_id and d.uuid=p_transfer_uuid and 2=(
      select count(*) from public.financial_accounts f
      where f.id in (d.from_account_id,d.to_account_id)
        and (f.branch_id is null or erp.can_access_branch(f.branch_id,true)))
    for update;
  if not found then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Transfer unavailable in operating scope');
  end if;
  perform 1 from public.financial_accounts a
    where a.id in (draft.from_account_id,draft.to_account_id)
      and (a.branch_id is null or erp.can_access_branch(a.branch_id,true))
    order by a.id for share;
  get diagnostics account_count = row_count;
  if account_count<>2 then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Transfer accounts outside operating scope');
  end if;

  select r.* into prior from erp.money_transfer_cancel_receipts r
    where r.actor_id=actor and r.request_id=p_request_id;
  replayed := found;
  if replayed then
    if prior.transfer_id<>draft.id or prior.transfer_uuid<>draft.uuid
       or prior.expected_updated_at<>p_expected_updated_at then
      perform erp.raise_err('ERP22','INVALID_STATE','Cancellation request changed','TRANSFER_CANCEL_CONFLICT');
    end if;
    if draft.status<>'CANCELLED' then
      perform erp.raise_err('ERP22','INVALID_STATE','Cancellation receipt mismatch','TRANSFER_CANCEL_UNAVAILABLE');
    end if;
  else
    if draft.status<>'DRAFT' or draft.reversal_of_id is not null then
      perform erp.raise_err('ERP02','DOC_BAD_TRANSITION','Only an original draft can be cancelled');
    end if;
    if draft.updated_at is distinct from p_expected_updated_at then
      perform erp.raise_err('ERP22','INVALID_STATE','Transfer revision changed','TRANSFER_CANCEL_STALE');
    end if;
    if exists (select 1 from public.financial_transactions f where f.source_money_transfer_id=draft.id)
       or exists (select 1 from public.journal_entries j where j.source_type='MONEY_TRANSFER' and j.source_id=draft.id)
       or exists (select 1 from public.money_transfers t where t.reversal_of_id=draft.id) then
      perform erp.raise_err('ERP22','INVALID_STATE','Draft already has effects','TRANSFER_CANCEL_EFFECTS');
    end if;
    update public.money_transfers t set status='CANCELLED'
      where t.id=draft.id and t.status='DRAFT' and t.updated_at=p_expected_updated_at
      returning t.* into strict draft;
    insert into erp.money_transfer_cancel_receipts(actor_id,request_id,transfer_id,transfer_uuid,expected_updated_at)
      values(actor,p_request_id,draft.id,draft.uuid,p_expected_updated_at);
  end if;
  return jsonb_build_object('transfer_id',draft.id,'status',draft.status,'updated_at',draft.updated_at,'replayed',replayed);
end $cancel$;
revoke execute on function public.cancel_money_transfer_draft(uuid,bigint,uuid,timestamptz) from public,anon,service_role;
grant execute on function public.cancel_money_transfer_draft(uuid,bigint,uuid,timestamptz) to authenticated;

do $acl$
declare
  endpoint regprocedure := 'public.cancel_money_transfer_draft(uuid,bigint,uuid,timestamptz)'::regprocedure;
begin
  if exists (select 1 from (values ('anon'),('authenticated'),('service_role')) r(role_name)
    where has_table_privilege(r.role_name,'erp.money_transfer_cancel_receipts','SELECT,INSERT,UPDATE,DELETE,TRUNCATE,REFERENCES,TRIGGER')
       or has_any_column_privilege(r.role_name,'erp.money_transfer_cancel_receipts','SELECT,INSERT,UPDATE,REFERENCES'))
    or has_function_privilege('anon',endpoint,'EXECUTE')
    or has_function_privilege('service_role',endpoint,'EXECUTE')
    or not has_function_privilege('authenticated',endpoint,'EXECUTE') then
    raise exception 'Unsafe T-B2 cancellation grants';
  end if;
end $acl$;
