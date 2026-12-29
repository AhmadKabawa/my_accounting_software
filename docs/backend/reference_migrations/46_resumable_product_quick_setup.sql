-- Test project only: test vaude store with claude (mgtkjmkaydqrugvhplci).
-- The canonical draft and variant saves precede this atomic, retry-safe step.
begin;

create table if not exists erp.product_quick_setup_receipts (
  product_id bigint primary key references public.products(id) on delete cascade,
  completed_at timestamptz not null default now(),
  variant_count integer not null check (variant_count between 1 and 500)
);
revoke all on erp.product_quick_setup_receipts from public, anon, authenticated;

create or replace function public.get_product_quick_setup(
  p_product bigint, p_branch bigint
)
returns jsonb language plpgsql stable security definer set search_path to '' as $$
declare
  v_result jsonb;
begin
  if auth.uid() is null or p_branch is null
      or not coalesce(erp.can_access_branch(p_branch), false)
      or not (erp.is_super_admin() or exists (
        select from public.user_branch_access a
        where a.user_id = auth.uid() and a.branch_id = p_branch
          and a.can_view and a.can_operate
      ))
      or not erp.has_permission('catalog.manage')
      or not erp.has_permission('costs.manage')
      or not erp.has_permission('pricing.manage') then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Product setup access denied');
  end if;
  select jsonb_build_object(
    'name', p.name,
    'is_draft', p.status = 'draft',
    'complete', r.product_id is not null,
    'variant_ids', array(
      select v.id from public.product_variants v where v.product_id = p.id order by v.id
    ),
    'base_currency_id', bc.id,
    'base_currency_code', bc.code,
    'base_currency_decimals', bc.decimal_places,
    'price_lists', (
      select coalesce(jsonb_agg(jsonb_build_object(
        'id', l.price_list_id,
        'name', l.name,
        'currency_id', l.currency_id,
        'currency_code', c.code,
        'currency_decimals', c.decimal_places,
        'is_default', l.is_default
      ) order by l.is_default desc, l.price_list_id), '[]'::jsonb)
      from public.get_allowed_price_lists(p_branch, null, null) l
      join public.currencies c on c.id = l.currency_id and c.is_active
    )
  ) into v_result
  from public.products p
  left join erp.product_quick_setup_receipts r on r.product_id = p.id
  left join public.currencies bc on bc.id = erp.base_currency_id() and bc.is_active
  where p.id = p_product;
  if v_result is null then
    perform erp.raise_err('ERP22','INVALID_STATE','Product draft not found');
  end if;
  return v_result;
end;
$$;

create or replace function public.finish_product_quick_setup(
  p_product bigint, p_branch bigint, p_variant_ids bigint[],
  p_price_list bigint, p_price numeric, p_cost numeric, p_reason text
)
returns jsonb language plpgsql security definer set search_path to '' as $$
declare
  v_status text;
  v_ids bigint[];
  v_price_currency bigint;
  v_cost_currency bigint;
  v_price_decimals integer;
  v_cost_decimals integer;
  v_priced integer;
  v_costed integer;
begin
  if auth.uid() is null or p_branch is null
      or not coalesce(erp.can_access_branch(p_branch), false)
      or not (erp.is_super_admin() or exists (
        select from public.user_branch_access a
        where a.user_id = auth.uid() and a.branch_id = p_branch
          and a.can_view and a.can_operate
      ))
      or not erp.has_permission('catalog.manage')
      or not erp.has_permission('costs.manage')
      or not erp.has_permission('pricing.manage') then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Product setup access denied');
  end if;

  select p.status::text into v_status from public.products p where p.id = p_product for update;
  if exists(select from erp.product_quick_setup_receipts r where r.product_id = p_product) then
    return public.get_product_quick_setup(p_product, p_branch);
  end if;
  if v_status is distinct from 'draft' or p_price is null or p_price <= 0
      or p_cost is null or p_cost < 0 or p_reason is null
      or p_price::text in ('NaN','Infinity','-Infinity')
      or p_cost::text in ('NaN','Infinity','-Infinity')
      or length(btrim(p_reason)) not between 1 and 500 then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid product setup');
  end if;

  select c.id, c.decimal_places into v_price_currency, v_price_decimals
  from public.price_lists pl
  join public.currencies c on c.id = pl.currency_id and c.is_active
  where pl.id = p_price_list and pl.is_active
    and exists (
      select from public.get_allowed_price_lists(p_branch, null, null) l
      where l.price_list_id = pl.id and l.currency_id = c.id
    )
  for update of pl;
  select c.id, c.decimal_places into v_cost_currency, v_cost_decimals
  from public.currencies c where c.id = erp.base_currency_id() and c.is_active;
  if v_price_currency is null or v_cost_currency is null
      or p_price <> round(p_price, v_price_decimals)
      or p_cost <> round(p_cost, v_cost_decimals) then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid setup currency or precision');
  end if;

  perform 1 from public.product_variants v where v.product_id = p_product order by v.id for update;
  select array_agg(v.id order by v.id) into v_ids
  from public.product_variants v where v.product_id = p_product;
  if v_ids is null or cardinality(v_ids) > 500 or p_variant_ids is distinct from v_ids then
    perform erp.raise_err('ERP30','CONFLICT','Product variants changed; reload setup');
  end if;

  -- Initial setup cannot replace prices (including scheduled ones) or costs.
  if exists(select from public.variant_prices p
      where p.variant_id = any(v_ids) and p.price_list_id = p_price_list)
      or exists(select from public.variant_costs c
        where c.variant_id = any(v_ids)
          and (c.average_cost is not null or c.last_purchase_cost is not null))
      or exists(select from public.inventory_balances b
        where b.variant_id = any(v_ids) and b.quantity_on_hand <> 0) then
    perform erp.raise_err('ERP22','INVALID_STATE','Product already has pricing or costs');
  end if;

  select r.updated_count into v_priced
  from public.set_variants_price(v_ids, p_price_list, p_price, v_price_currency, p_reason, 'manual') r;
  select r.affected_count into v_costed
  from public.set_variants_cost(v_ids, p_cost, v_cost_currency, p_reason) r;
  if v_priced is distinct from cardinality(v_ids) or v_costed is distinct from cardinality(v_ids) then
    perform erp.raise_err('ERP22','INVALID_STATE','Product setup did not cover every variant');
  end if;
  insert into erp.product_quick_setup_receipts(product_id,variant_count)
  values (p_product,cardinality(v_ids));
  return public.get_product_quick_setup(p_product, p_branch);
end;
$$;

revoke all on function public.get_product_quick_setup(bigint,bigint) from public, anon;
revoke all on function public.finish_product_quick_setup(bigint,bigint,bigint[],bigint,numeric,numeric,text)
  from public, anon;
grant execute on function public.get_product_quick_setup(bigint,bigint) to authenticated;
grant execute on function public.finish_product_quick_setup(bigint,bigint,bigint[],bigint,numeric,numeric,text)
  to authenticated;
notify pgrst,'reload schema';
commit;
