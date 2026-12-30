do $baseline$ begin
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.opening_readiness()'::regprocedure)='0a7e9eda49b16602195e7842162099e0', 'Opening readiness baseline changed';
  assert to_regprocedure('public.opening_readiness(bigint)') is null and to_regclass('erp.opening_readiness_signoffs') is null;
end $baseline$;

create table erp.opening_readiness_signoffs (
  scope_key bigint primary key,
  branch_id bigint references public.branches(id),
  snapshot text not null,
  approved_by uuid not null,
  approved_at timestamptz not null,
  evidence_reference text not null,
  check (scope_key=coalesce(branch_id,0) and (branch_id is null or branch_id>0))
);
alter table erp.opening_readiness_signoffs enable row level security;
revoke all on erp.opening_readiness_signoffs from public, anon, authenticated;

-- Branch counts include shared warehouses/accounts. Customer and supplier openings
-- are organization-wide because their opening ledger entries have no branch key.
create function erp.opening_readiness_snapshot(p_branch bigint) returns jsonb
language sql stable security definer set search_path='' as $snapshot$
with balances as (
  select b.variant_id,b.warehouse_id,w.is_sellable,w.is_active,b.quantity_on_hand
  from public.inventory_balances b join public.warehouses w on w.id=b.warehouse_id
  where b.quantity_on_hand>0 and (p_branch is null or w.branch_id is null or w.branch_id=p_branch)
), inventory as (
  select b.*,c.variant_id is not null has_cost,c.currency_id,c.average_cost,c.last_purchase_cost,
    (b.is_active and b.is_sellable and v.is_active and p.status='published') sellable
  from balances b join public.product_variants v on v.id=b.variant_id
  join public.products p on p.id=v.product_id left join public.variant_costs c on c.variant_id=b.variant_id
), accounts as (
  select f.id,f.currency_id,f.gl_account_id
  from public.financial_accounts f
  where f.is_active and (p_branch is null or f.branch_id is null or f.branch_id=p_branch)
), openings as (
  select t.id,t.financial_account_id,t.currency_id,t.amount,t.direction,t.transaction_date
  from public.financial_transactions t join accounts a on a.id=t.financial_account_id
  where t.transaction_type='OPENING'
), counterparties as (
  select 'CUSTOMER' typ,c.party_id from public.customers c join public.parties p on p.id=c.party_id where c.is_active and p.is_active
  union
  select 'SUPPLIER',s.party_id from public.suppliers s join public.parties p on p.id=s.party_id where s.is_active and p.is_active
), facts as (
  select
    (select count(distinct i.variant_id) from inventory i where not i.has_cost) missing_stock,
    md5(jsonb_build_array(
      (select jsonb_agg(to_jsonb(i) order by i.warehouse_id,i.variant_id) from inventory i),
      (select jsonb_agg(to_jsonb(a) order by a.id) from accounts a),
      (select jsonb_agg(to_jsonb(o) order by o.id) from openings o),
      (select jsonb_agg(to_jsonb(c) order by c.typ,c.party_id) from counterparties c),
      (select jsonb_agg(jsonb_build_array(l.id,l.party_id,l.currency_id,l.source_type,l.debit,l.credit,l.entry_date) order by l.id)
       from public.party_ledger_entries l
       where l.entry_type='OPENING' and exists(select 1 from counterparties c where c.party_id=l.party_id))
    )::text) snapshot
), state as (
  select f.*,exists(select 1 from erp.opening_readiness_signoffs a
    where a.scope_key=coalesce(p_branch,0) and a.snapshot=f.snapshot) approved
  from facts f
)
select jsonb_build_object(
  'scope_branch_id',p_branch,
  'require_cost_on_sale',coalesce(erp.get_setting('REQUIRE_COST_ON_SALE',p_branch),'N'),
  'variants_total',(select count(*) from public.product_variants),
  'variants_without_cost',(select count(*) from public.product_variants v
    where not exists(select 1 from public.variant_costs c where c.variant_id=v.id)),
  'variants_with_stock_without_cost',s.missing_stock,
  'financial_accounts_without_opening',(select count(*) from accounts a where not exists(select 1 from openings o where o.financial_account_id=a.id)),
  'opening_stock_movements',(select count(*) from public.stock_movements m join public.warehouses w on w.id=m.warehouse_id
    where m.movement_type='OPENING' and (p_branch is null or w.branch_id is null or w.branch_id=p_branch)),
  'is_ready',s.missing_stock=0 and s.approved,
  'missing',to_jsonb(array_remove(array[case when s.missing_stock>0 then 'POSITIVE_STOCK_WITHOUT_COST' end,
                                     case when not s.approved then 'OPENING_REVIEW_REQUIRED' end]::text[],null)),
  'snapshot',s.snapshot)
from state s;
$snapshot$;

create function erp.lock_opening_readiness() returns void
language plpgsql volatile security definer set search_path='' as $lock$
begin
  if current_setting('transaction_isolation')<>'read committed' then
    raise exception using errcode='25001',message='Opening readiness requires READ COMMITTED';
  end if;
  -- Acquire one write-conflicting lock order in both entry points, then read a new snapshot.
  lock table public.branches,public.customers,public.financial_accounts,public.financial_transactions,
    public.inventory_balances,public.parties,public.party_ledger_entries,public.product_variants,
    public.products,public.suppliers,public.variant_costs,public.warehouses in share mode;
  lock table erp.opening_readiness_signoffs in share row exclusive mode;
end $lock$;

create or replace function public.opening_readiness() returns jsonb
language plpgsql stable security definer set search_path='' as $readiness$
begin
  perform erp.require_perm(array['accounting.manage','accounting.view']);
  return erp.opening_readiness_snapshot(null);
end $readiness$;

create function public.opening_readiness(p_branch bigint) returns jsonb
language plpgsql stable security definer set search_path='' as $readiness$
begin
  perform erp.require_perm(array['accounting.manage','accounting.view','settings.manage']);
  if auth.uid() is not null and (p_branch is null or not erp.can_access_branch(p_branch,false)) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Branch unavailable');
  end if;
  return erp.opening_readiness_snapshot(p_branch);
end $readiness$;

create function public.approve_opening_readiness(
  p_branch bigint,p_snapshot text,p_sellable_costs_reviewed boolean,
  p_accounts_and_parties_reconciled boolean,p_zero_balances_approved boolean,p_evidence_reference text
) returns jsonb language plpgsql volatile security definer set search_path='' as $approve$
declare readiness jsonb;
begin
  if auth.uid() is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','A signed-in approver is required'); end if;
  perform erp.require_perm(array['accounting.manage']);
  perform erp.require_perm(array['settings.manage']);
  if p_branch is not null then perform erp.require_branch(p_branch); end if;
  perform erp.lock_opening_readiness();
  if p_branch is null and exists(select 1 from public.branches b where b.is_active and not erp.can_access_branch(b.id,true)) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Global approval requires operating access to every active branch');
  end if;
  if p_branch is not null and not exists(select 1 from public.branches b where b.id=p_branch and b.is_active) then
    perform erp.raise_err('ERP22','INVALID_STATE','Active branch required');
  end if;
  readiness:=erp.opening_readiness_snapshot(p_branch);
  if p_sellable_costs_reviewed is not true or p_accounts_and_parties_reconciled is not true
    or p_zero_balances_approved is not true or coalesce(length(btrim(p_evidence_reference)),0) not between 1 and 500
    or p_snapshot is distinct from readiness->>'snapshot'
    or (readiness->>'variants_with_stock_without_cost')::bigint<>0 then
    perform erp.raise_err('ERP22','INVALID_STATE','Opening review is incomplete or stale','OPENING_NOT_READY');
  end if;
  insert into erp.opening_readiness_signoffs(scope_key,branch_id,snapshot,approved_by,approved_at,evidence_reference)
  values(coalesce(p_branch,0),p_branch,p_snapshot,auth.uid(),clock_timestamp(),btrim(p_evidence_reference))
  on conflict(scope_key) do update set snapshot=excluded.snapshot,approved_by=excluded.approved_by,
    approved_at=excluded.approved_at,evidence_reference=excluded.evidence_reference;
  return erp.opening_readiness_snapshot(p_branch);
end $approve$;

create function erp.require_opening_ready(p_branch bigint) returns void
language plpgsql volatile security definer set search_path='' as $ready$
begin
  perform erp.lock_opening_readiness();
  if not coalesce((erp.opening_readiness_snapshot(p_branch)->>'is_ready')::boolean,false) then
    perform erp.raise_err('ERP22','INVALID_STATE','Opening readiness has not been approved for this scope','OPENING_NOT_READY');
  end if;
end $ready$;

create function erp.guard_opening_policy_settings() returns trigger
language plpgsql volatile security definer set search_path='' as $settings$
begin
  -- Removing a branch override can enable the inherited global Y.
  if tg_op in ('DELETE','UPDATE') and old.setting_key='REQUIRE_COST_ON_SALE'
    and old.scope_type='BRANCH' and old.value_text='N' then
    if tg_op='DELETE' or row(new.setting_key,new.scope_type,new.branch_id) is distinct from row(old.setting_key,old.scope_type,old.branch_id) then
      perform erp.require_perm(array['settings.manage']);
      perform erp.require_branch(old.branch_id);
      if erp.get_setting('REQUIRE_COST_ON_SALE')='Y' then perform erp.require_opening_ready(old.branch_id); end if;
    end if;
  end if;
  if tg_op='DELETE' then return old; end if;
  if new.setting_key not in ('REQUIRE_COST_ON_SALE','COST_METHOD','NEGATIVE_STOCK_POLICY') then return new; end if;
  perform erp.require_perm(array['settings.manage']);
  if new.scope_type='BRANCH' then perform erp.require_branch(new.branch_id); end if;
  if (new.setting_key='COST_METHOD' and new.value_text not in ('LAST','AVG'))
    or (new.setting_key='NEGATIVE_STOCK_POLICY' and new.value_text<>'BLOCK')
    or (new.setting_key='REQUIRE_COST_ON_SALE' and new.value_text not in ('N','Y')) then
    perform erp.raise_err('ERP22','INVALID_STATE','Unsupported policy value','INVALID_SETTING_VALUE');
  end if;
  if new.setting_key='REQUIRE_COST_ON_SALE' and new.value_text='Y' then
    if tg_op='INSERT' or row(new.setting_key,new.scope_type,new.branch_id,new.value_text)
       is distinct from row(old.setting_key,old.scope_type,old.branch_id,old.value_text) then
      perform erp.require_opening_ready(new.branch_id);
    end if;
  end if;
  return new;
end $settings$;
create trigger b74_guard_opening_policy before insert or update or delete on public.settings
for each row execute function erp.guard_opening_policy_settings();

create function public.set_opening_cost_policy(p_branch bigint,p_enabled boolean) returns text
language plpgsql volatile security definer set search_path='' as $save$
declare value text;
begin
  perform erp.require_perm(array['settings.manage']);
  if p_enabled is null then perform erp.raise_err('ERP22','INVALID_STATE','Enabled value required'); end if;
  if p_branch is not null then perform erp.require_branch(p_branch); end if;
  value:=case when p_enabled then 'Y' else 'N' end;
  if p_branch is null then
    update public.settings set value_text=value where scope_type='GLOBAL' and setting_key='REQUIRE_COST_ON_SALE';
    if not found then
      insert into public.settings(scope_type,setting_key,value_text) values('GLOBAL','REQUIRE_COST_ON_SALE',value)
      on conflict(setting_key) where scope_type='GLOBAL' do update set value_text=excluded.value_text;
    end if;
  else
    update public.settings set value_text=value where scope_type='BRANCH' and branch_id=p_branch and setting_key='REQUIRE_COST_ON_SALE';
    if not found then
      insert into public.settings(scope_type,branch_id,setting_key,value_text) values('BRANCH',p_branch,'REQUIRE_COST_ON_SALE',value)
      on conflict(branch_id,setting_key) where scope_type='BRANCH' do update set value_text=excluded.value_text;
    end if;
  end if;
  return value;
end $save$;

revoke execute on function erp.opening_readiness_snapshot(bigint),erp.lock_opening_readiness(),
 erp.require_opening_ready(bigint),erp.guard_opening_policy_settings() from public,anon,authenticated;
revoke execute on function public.opening_readiness(bigint),
 public.approve_opening_readiness(bigint,text,boolean,boolean,boolean,text),
 public.set_opening_cost_policy(bigint,boolean) from public,anon;
grant execute on function public.opening_readiness(bigint),
 public.approve_opening_readiness(bigint,text,boolean,boolean,boolean,text),
 public.set_opening_cost_policy(bigint,boolean) to authenticated,service_role;
notify pgrst,'reload schema';
