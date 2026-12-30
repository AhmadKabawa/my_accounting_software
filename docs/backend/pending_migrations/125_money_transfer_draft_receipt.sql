begin;
set local search_path = pg_catalog, public;
set local lock_timeout = '4s';
do $baseline$
begin
  if to_regclass('erp.money_transfer_draft_requests') is not null
     or to_regprocedure('public.get_money_transfer_draft_receipt(uuid)') is not null
     or to_regprocedure('public.save_money_transfer_draft(uuid,bigint,bigint,numeric,numeric,timestamptz,bigint,text)') is not null
     or md5(pg_get_functiondef('public.post_money_transfer(bigint)'::regprocedure)) is distinct from 'ab82e4b1e9547a1dfc0a75c00f1caa53'
     or md5(pg_get_functiondef('public.reverse_money_transfer(bigint,text)'::regprocedure)) is distinct from 'f8af27ac6146c51451dc20897dfdc9dc'
     or (select count(*) from pg_trigger t
         where t.tgrelid='public.money_transfers'::regclass and t.tgenabled='O'
           and (t.tgname,md5(pg_get_functiondef(t.tgfoid))) in (
             ('trg_00_fx_rate_guard','b9ce8285e56a17d6180e599b8d841c74'),
             ('trg_guard','76c2eb40c94c4ca58dc19227993e86e0'),
             ('trg_forbid_direct_post','03dd8227f354a0c1894ede8a7d63aaa9'),
             ('trg_actor','c9329d0a68d683ab2c27656d6d42b360')
           )
     )<>4 then
    raise exception '125 money transfer baseline changed';
  end if;
end $baseline$;

create table erp.money_transfer_draft_requests (
  actor_id uuid not null,
  request_id uuid not null,
  request jsonb not null,
  from_branch_id bigint,
  to_branch_id bigint,
  transfer_id bigint not null,
  transfer_uuid uuid not null,
  primary key (actor_id, request_id)
);
alter table erp.money_transfer_draft_requests enable row level security;

create function public.get_money_transfer_draft_receipt(p_request_id uuid)
returns jsonb language plpgsql stable security definer set search_path = '' as $receipt$
declare
  v_actor uuid := auth.uid();
  v_prior erp.money_transfer_draft_requests%rowtype;
  v_transfer public.money_transfers%rowtype;
begin
  if v_actor is null then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Authenticated transfer actor required');
  end if;
  perform erp.require_perm(array['finance.manage']);
  if p_request_id is null then
    perform erp.raise_err('ERP22','INVALID_STATE','Transfer request identity required');
  end if;
  select * into v_prior from erp.money_transfer_draft_requests q
    where q.actor_id=v_actor and q.request_id=p_request_id;
  if not found then return null; end if;
  if (v_prior.from_branch_id is not null and not erp.can_access_branch(v_prior.from_branch_id,true))
     or (v_prior.to_branch_id is not null and not erp.can_access_branch(v_prior.to_branch_id,true)) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Transfer receipt outside operating scope');
  end if;
  select t.* into v_transfer from public.money_transfers t
    where t.id=v_prior.transfer_id and t.uuid=v_prior.transfer_uuid and t.created_by=v_actor
      and t.from_account_id=(v_prior.request->>'from_account_id')::bigint
      and t.to_account_id=(v_prior.request->>'to_account_id')::bigint;
  if not found then
    perform erp.raise_err('ERP22','INVALID_STATE','Transfer receipt no longer matches its draft','TRANSFER_REQUEST_UNAVAILABLE');
  end if;
  if (select count(*) from public.financial_accounts a
      where a.id in (v_transfer.from_account_id,v_transfer.to_account_id)
        and (a.branch_id is null or erp.can_access_branch(a.branch_id,true)))<>2 then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Transfer accounts outside operating scope');
  end if;
  return jsonb_build_object('transfer_id',v_transfer.id,'status',v_transfer.status,'replayed',true);
end $receipt$;
revoke execute on function public.get_money_transfer_draft_receipt(uuid) from public, anon, service_role;
grant execute on function public.get_money_transfer_draft_receipt(uuid) to authenticated;

create function public.save_money_transfer_draft(
  p_request_id uuid, p_from_account_id bigint, p_to_account_id bigint,
  p_from_amount numeric, p_to_amount numeric, p_transfer_date timestamptz,
  p_related_party_id bigint default null, p_notes text default null
)
returns jsonb language plpgsql security definer set search_path = '' as $draft$
declare
  v_actor uuid := auth.uid();
  v_request jsonb;
  v_note text := nullif(btrim(p_notes),'');
  v_prior erp.money_transfer_draft_requests%rowtype;
  v_transfer public.money_transfers%rowtype;
  v_from public.financial_accounts%rowtype;
  v_to public.financial_accounts%rowtype;
begin
  if v_actor is null then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Authenticated transfer actor required');
  end if;
  perform erp.require_perm(array['finance.manage']);
  if p_request_id is null or p_from_account_id is null or p_to_account_id is null
     or p_from_account_id=p_to_account_id or p_transfer_date is null or not isfinite(p_transfer_date)
     or p_from_amount is null or p_to_amount is null or p_from_amount<=0 or p_to_amount<=0
     or p_from_amount::text in ('NaN','Infinity','-Infinity') or p_to_amount::text in ('NaN','Infinity','-Infinity') then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid transfer draft input');
  end if;

  perform pg_advisory_xact_lock(hashtextextended(v_actor::text||':transfer-draft:'||p_request_id::text,0));
  select * into v_from from public.financial_accounts where id=p_from_account_id;
  select * into v_to from public.financial_accounts where id=p_to_account_id;
  if v_from.id is null or v_to.id is null
     or (v_from.branch_id is not null and not erp.can_access_branch(v_from.branch_id,true))
     or (v_to.branch_id is not null and not erp.can_access_branch(v_to.branch_id,true)) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Transfer accounts outside operating scope');
  end if;
  if p_related_party_id is not null and (
      not erp.has_permission('parties.view')
      or not exists(select 1 from public.parties where id=p_related_party_id)
  ) then perform erp.raise_err('ERP16','PERMISSION_DENIED','Transfer party outside read scope'); end if;

  v_request:=jsonb_build_object('from_account_id',p_from_account_id,'to_account_id',p_to_account_id,
    'from_amount',p_from_amount,'to_amount',p_to_amount,'transfer_epoch',extract(epoch from p_transfer_date),
    'related_party_id',p_related_party_id,'notes',v_note);
  select * into v_prior from erp.money_transfer_draft_requests q
    where q.actor_id=v_actor and q.request_id=p_request_id;
  if found then
    if v_prior.request is distinct from v_request then
      perform erp.raise_err('ERP22','INVALID_STATE','Transfer request payload changed','TRANSFER_REQUEST_CONFLICT');
    end if;
    return public.get_money_transfer_draft_receipt(p_request_id);
  end if;

  if not v_from.is_active or not v_to.is_active then
    perform erp.raise_err('ERP22','INVALID_STATE','Transfer account is inactive');
  end if;
  insert into public.money_transfers(from_account_id,to_account_id,from_amount,to_amount,
    transfer_date,related_party_id,notes,status,created_by)
  values(p_from_account_id,p_to_account_id,p_from_amount,p_to_amount,p_transfer_date,
    p_related_party_id,v_note,'DRAFT',v_actor) returning * into v_transfer;
  insert into erp.money_transfer_draft_requests(actor_id,request_id,request,from_branch_id,to_branch_id,transfer_id,transfer_uuid)
  values(v_actor,p_request_id,v_request,v_from.branch_id,v_to.branch_id,v_transfer.id,v_transfer.uuid);
  return jsonb_build_object('transfer_id',v_transfer.id,'status',v_transfer.status,'replayed',false);
end $draft$;
revoke execute on function public.save_money_transfer_draft(uuid,bigint,bigint,numeric,numeric,timestamptz,bigint,text)
  from public, anon, service_role;
grant execute on function public.save_money_transfer_draft(uuid,bigint,bigint,numeric,numeric,timestamptz,bigint,text)
  to authenticated;

do $acl$
begin
  if exists (
    select 1 from (values ('anon'),('authenticated'),('service_role')) r(role_name)
    where has_table_privilege(r.role_name,'erp.money_transfer_draft_requests','SELECT,INSERT,UPDATE,DELETE,TRUNCATE,REFERENCES,TRIGGER')
       or has_any_column_privilege(r.role_name,'erp.money_transfer_draft_requests','SELECT,INSERT,UPDATE,REFERENCES')
  ) or has_function_privilege('anon','public.get_money_transfer_draft_receipt(uuid)','EXECUTE')
    or has_function_privilege('service_role','public.get_money_transfer_draft_receipt(uuid)','EXECUTE')
    or not has_function_privilege('authenticated','public.get_money_transfer_draft_receipt(uuid)','EXECUTE')
    or has_function_privilege('anon','public.save_money_transfer_draft(uuid,bigint,bigint,numeric,numeric,timestamptz,bigint,text)','EXECUTE')
    or has_function_privilege('service_role','public.save_money_transfer_draft(uuid,bigint,bigint,numeric,numeric,timestamptz,bigint,text)','EXECUTE')
    or not has_function_privilege('authenticated','public.save_money_transfer_draft(uuid,bigint,bigint,numeric,numeric,timestamptz,bigint,text)','EXECUTE') then
    raise exception '125 transfer draft ACL is unsafe';
  end if;
end $acl$;
commit;
