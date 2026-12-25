-- Display only. The caller supplies already readable amounts, never record IDs.
create function erp.fx_display_multiplier(
  p_from bigint,p_to bigint,p_at timestamptz,p_branch bigint,p_kind text
)
returns numeric language plpgsql stable security definer set search_path to ''
as $$
begin
  if p_from=p_to then return 1; end if;
  if p_kind='PRICE' then
    return (erp.fx_operational_conversion(p_from,p_to,p_at,p_branch,'PRICE')->>'rate')::numeric;
  end if;
  return erp.fx_cross_quote(p_from,p_to,'BOOK',p_at,p_branch);
exception when sqlstate 'ERP15' then
  return null;
end
$$;
revoke all on function erp.fx_display_multiplier(bigint,bigint,timestamptz,bigint,text)
  from public,anon,authenticated;

create function public.get_fx_display_amounts(
  p_amounts jsonb,p_targets bigint[],p_kind text,p_branch_id bigint default null
)
returns jsonb language plpgsql stable security definer set search_path to ''
as $$
declare
  v_result jsonb;
  v_at timestamptz:=statement_timestamp();
begin
  if auth.uid() is null
    or not erp.has_any_permission(array['catalog.manage','pricing.manage','costs.view',
      'finance.view','finance.payments','accounting.view','reports.view',
      'purchasing.view','purchasing.create','purchasing.post'])
    or (p_branch_id is not null and not erp.can_access_branch(p_branch_id,false)) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Display scope is not accessible');
  end if;
  if jsonb_typeof(p_amounts) is distinct from 'array' then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid display amount array');
  end if;
  if jsonb_array_length(p_amounts)>20000
    or p_kind is null or p_kind not in ('PRICE','BOOK')
    or coalesce(cardinality(p_targets),0) not between 1 and 2
    or exists (
      select 1 from unnest(p_targets) t(id)
      where not exists (select 1 from public.currencies c where c.id=t.id and c.is_active)
    ) or exists (
      select 1 from jsonb_array_elements(p_amounts) a
      where coalesce(a->>'amount','') !~ '^-?[0-9]{1,24}(\.[0-9]{1,12})?$'
         or coalesce(a->>'currency_id','') !~ '^[0-9]{1,18}$'
    ) then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid display conversion batch');
  end if;

  with amounts as materialized (
    select distinct (a->>'currency_id')::bigint as source_id,(a->>'amount')::numeric as amount
    from jsonb_array_elements(p_amounts) a
    join public.currencies c on c.id=(a->>'currency_id')::bigint and c.is_active
  ), pairs as materialized (
    select s.source_id,t.id as target_id,
      erp.fx_display_multiplier(s.source_id,t.id,v_at,p_branch_id,p_kind) as rate
    from (select distinct source_id from amounts) s
    cross join (select distinct unnest(p_targets) as id) t
  )
  select coalesce(jsonb_agg(jsonb_build_object(
    'source_currency_id',a.source_id,'source_amount',a.amount::text,
    'currency_id',c.id,'code',c.code,'decimal_places',c.decimal_places,
    'rounding_method',c.rounding_method,
    'amount',case when a.source_id=c.id then a.amount::text
      else erp.round_currency(a.amount*p.rate,c.id)::text end
  )), '[]'::jsonb) into v_result
  from amounts a join pairs p using(source_id)
  join public.currencies c on c.id=p.target_id
  where p.rate is not null;
  return jsonb_build_object('amounts',v_result);
end
$$;
revoke all on function public.get_fx_display_amounts(jsonb,bigint[],text,bigint) from public,anon;
grant execute on function public.get_fx_display_amounts(jsonb,bigint[],text,bigint) to authenticated;
notify pgrst,'reload schema';
