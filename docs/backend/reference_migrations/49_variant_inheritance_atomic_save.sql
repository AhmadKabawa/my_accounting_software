-- VAUDE test project mgtkjmkaydqrugvhplci. Requires B-57, B1 and B-78.
-- Reuse versioned product save and the canonical writers in one transaction.
begin;

create or replace function public.save_product_with_variant_inheritance(
  p_product_id bigint,
  p_expected_updated_at timestamptz,
  p_payload jsonb,
  p_inheritance jsonb
)
returns jsonb language plpgsql volatile security invoker set search_path to '' as $$
declare
  v_result jsonb;
  v_branch bigint;
  v_list bigint;
  v_facts jsonb;
  v_changed integer;
  v_item record;
  v_value record;
begin
  if auth.uid() is null or not erp.has_permission('catalog.manage') then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Product management required');
  end if;
  if jsonb_typeof(p_inheritance) is distinct from 'array'
     or jsonb_typeof(p_payload->'variants') is distinct from 'array' then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid inheritance payload');
  end if;
  if jsonb_array_length(p_inheritance) not between 1 and 200
     or (select count(distinct plan->>'temp_id')
         from jsonb_array_elements(p_inheritance) plan) <> jsonb_array_length(p_inheritance) then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid inheritance targets');
  end if;

  v_branch := (p_inheritance->0->>'branch_id')::bigint;
  v_list := (p_inheritance->0->>'price_list_id')::bigint;
  if v_branch is null or not erp.can_access_branch(v_branch) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Branch access required');
  end if;
  if exists(select 1 from jsonb_array_elements(p_inheritance) plan where plan ? 'price')
     and (v_list is null or not erp.has_permission('pricing.manage')) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Price management required');
  end if;
  if exists(select 1 from jsonb_array_elements(p_inheritance) plan where plan ? 'cost')
     and (not erp.has_permission('costs.view') or not erp.has_permission('costs.manage')) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Cost access required');
  end if;

  -- Read the approved reference amounts before the product save can alter
  -- identities or price-rule context. Compare every submitted reference.
  select jsonb_object_agg(f.variant_id, to_jsonb(f)) into v_facts
  from public.get_product_variant_facts(p_product_id, v_branch, v_list) f;

  for v_item in select * from jsonb_to_recordset(p_inheritance) as plan(
    temp_id text, branch_id bigint, price_list_id bigint, reason text,
    price jsonb, cost jsonb
  ) loop
    if v_item.branch_id is distinct from v_branch
       or v_item.price_list_id is distinct from v_list
       or v_item.reason is null or char_length(btrim(v_item.reason)) not between 1 and 500
       or (v_item.price is null and v_item.cost is null)
       or not exists(
         select 1 from jsonb_array_elements(p_payload->'variants') row
         where row->>'temp_id'=v_item.temp_id and row->>'id' is null
           and coalesce((row->>'is_active')::boolean,true)
       ) then
      perform erp.raise_err('ERP22','INVALID_STATE','Inheritance requires a new active variant');
    end if;
    for v_value in
      select * from (values
        ('price', 'price', 'price_currency_id', v_item.price),
        ('cost', 'average_cost', 'cost_currency_id', v_item.cost)
      ) as reference(kind, amount_key, currency_key, value)
      where value is not null
    loop
      if (v_value.value->>'amount') is null or (v_value.value->>'currency_id') is null
         or (v_facts->(v_value.value->>'reference_id')->>'is_active') is distinct from 'true'
         or (v_facts->(v_value.value->>'reference_id')->>v_value.amount_key)::numeric
             is distinct from (v_value.value->>'amount')::numeric
         or (v_facts->(v_value.value->>'reference_id')->>v_value.currency_key)::bigint
             is distinct from (v_value.value->>'currency_id')::bigint then
        perform erp.raise_err('ERP30','CONFLICT','Variant inheritance reference changed');
      end if;
    end loop;
  end loop;

  v_result := public.save_product_definition_full(p_product_id, p_expected_updated_at, p_payload);
  if exists(
    select 1 from jsonb_array_elements(p_inheritance) plan
    where v_result->'variant_id_map'->>(plan->>'temp_id') is null
       or v_facts ? (v_result->'variant_id_map'->>(plan->>'temp_id'))
  ) then
    perform erp.raise_err('ERP22','INVALID_STATE','New variant could not be resolved');
  end if;

  for v_item in
    select reference.kind, (reference.value->>'amount')::numeric as amount,
      (reference.value->>'currency_id')::bigint as currency_id,
      btrim(plan->>'reason') as reason,
      array_agg(distinct (v_result->'variant_id_map'->>(plan->>'temp_id'))::bigint) as ids
    from jsonb_array_elements(p_inheritance) plan
    cross join lateral (values ('price', plan->'price'), ('cost', plan->'cost')) reference(kind, value)
    where reference.value is not null
    group by 1, 2, 3, 4
    order by case when reference.kind='cost' then 0 else 1 end
  loop
    if v_item.kind='price' then
      select r.updated_count into v_changed from public.set_variants_price(
        v_item.ids, v_list, v_item.amount, v_item.currency_id, v_item.reason, 'manual'
      ) r;
    else
      select r.affected_count into v_changed from public.set_variants_cost(
        v_item.ids, v_item.amount, v_item.currency_id, v_item.reason
      ) r;
    end if;
    if v_changed is distinct from cardinality(v_item.ids) then
      perform erp.raise_err('ERP22','INVALID_STATE','Incomplete variant inheritance');
    end if;
  end loop;

  return v_result;
end $$;

revoke all on function public.save_product_with_variant_inheritance(bigint,timestamptz,jsonb,jsonb)
from public, anon;
grant execute on function public.save_product_with_variant_inheritance(bigint,timestamptz,jsonb,jsonb)
to authenticated;
notify pgrst,'reload schema';
commit;
