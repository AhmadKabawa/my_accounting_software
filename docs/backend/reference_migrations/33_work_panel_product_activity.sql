-- B5 initial cost activity. Missing modules are deliberately capability-gated until their
-- writers have a causal batch/scope contract; no raw audit payload or cost leaks.
begin;
create or replace function public.get_product_activity(p_product bigint,p_modules text[] default null,
  p_variant_ids bigint[] default null,p_from timestamptz default null,p_to timestamptz default null)
returns table(module text,event_id text,batch_id uuid,scope_json jsonb,occurred_at timestamptz,actor_id uuid,
  reason text,variant_count bigint,changes jsonb)
language plpgsql stable security definer set search_path to '' as $$
begin
  if auth.uid() is null or not erp.has_any_permission(array['catalog.view','catalog.manage','inventory.view',
    'inventory.adjust','purchasing.view','purchasing.create','sales.view','costs.view','pricing.manage']) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Product activity access denied');
  end if;
  if erp.has_permission('costs.view') and (p_modules is null or 'cost'=any(p_modules)) then
    return query
    select 'cost'::text,coalesce(a.batch_id::text,'cost:'||a.id::text),a.batch_id,
      coalesce(a.scope_json,jsonb_build_object('type','singleVariant','variant_ids',jsonb_build_array(a.target_id))),
      max(a.created_at),a.created_by,a.reason,count(*),
      jsonb_agg(jsonb_build_object('variant_id',v.id,'sku',v.sku,'old_cost',a.old_cost_base,'new_cost',a.new_cost_base)
                order by v.id,a.id)
    from public.cost_adjustments a join public.product_variants v on v.id=a.target_id and a.target_type='VARIANT'
    where v.product_id=p_product and (p_variant_ids is null or v.id=any(p_variant_ids))
      and (p_from is null or a.created_at>=p_from) and (p_to is null or a.created_at<p_to)
    group by coalesce(a.batch_id::text,'cost:'||a.id::text),a.batch_id,
      coalesce(a.scope_json,jsonb_build_object('type','singleVariant','variant_ids',jsonb_build_array(a.target_id))),a.created_by,a.reason
    order by max(a.created_at) desc,coalesce(a.batch_id::text,'cost:'||a.id::text) desc;
  end if;
end $$;
revoke all on function public.get_product_activity(bigint,text[],bigint[],timestamptz,timestamptz) from public,anon;
grant execute on function public.get_product_activity(bigint,text[],bigint[],timestamptz,timestamptz) to authenticated;
notify pgrst,'reload schema';
commit;
