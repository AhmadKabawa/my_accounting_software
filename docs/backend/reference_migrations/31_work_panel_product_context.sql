-- B4, lightweight identity and permission-filtered summaries, one RPC.
begin;
create or replace function public.get_product_context(p_product bigint)
returns jsonb language plpgsql stable security definer set search_path to '' as $$
declare
  v_result jsonb;
  v_cost_summary jsonb;
  v_price_summary jsonb;
begin
  if auth.uid() is null or not erp.has_any_permission(array[
    'catalog.view','catalog.manage','inventory.view','inventory.adjust',
    'purchasing.view','purchasing.create','sales.view','costs.view','pricing.manage'
  ]) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Product identity access denied');
  end if;
  select jsonb_build_object(
    'id', p.id, 'name', p.name, 'model_code', p.model_code, 'status', p.status,
    'primary_image', (select i.image_url from public.product_images i
                      where i.product_id=p.id and i.is_primary order by i.id limit 1),
    'colors', coalesce((select jsonb_agg(jsonb_build_object('id', c.id, 'name', c.name,
      'swatch_hex', (select cl.hex_code from public.product_color_components cc
                    join public.colors cl on cl.id=cc.color_id where cc.product_color_id=c.id
                    order by cc.is_primary desc, cc.sort_order nulls last, cc.id limit 1),
      'variant_count', (select count(*) from public.product_variants v where v.product_color_id=c.id and v.product_id=p.id))
      order by c.sort_order nulls last,c.id) from public.product_colors c where c.product_id=p.id),'[]'::jsonb),
    'sizes', coalesce((select jsonb_agg(jsonb_build_object('id',s.id,'name',s.name,
      'variant_count',(select count(*) from public.product_variants v where v.product_id=p.id and v.size_id=s.id))
      order by ps.sort_order nulls last,s.id) from public.product_sizes ps
      join public.sizes s on s.id=ps.size_id where ps.product_id=p.id),'[]'::jsonb),
    'active_count',(select count(*) from public.product_variants v where v.product_id=p.id and v.is_active),
    'inactive_count',(select count(*) from public.product_variants v where v.product_id=p.id and not v.is_active),
    'variants',coalesce((select jsonb_agg(jsonb_build_object('id',v.id,'sku',v.sku,
      'color_id',v.product_color_id,'size_id',v.size_id,'is_active',v.is_active) order by v.id)
      from public.product_variants v where v.product_id=p.id),'[]'::jsonb)
  ) into v_result from public.products p where p.id=p_product;
  if v_result is null then perform erp.raise_err('ERP22','INVALID_STATE','Product not found'); end if;
  if erp.has_permission('costs.view') then
    select jsonb_build_object('uniform',count(*)>0 and count(vc.average_cost)=count(*)
      and count(distinct (vc.average_cost,vc.currency_id))=1,
      'known_count',count(vc.average_cost)) into v_cost_summary
    from public.product_variants v left join public.variant_costs vc on vc.variant_id=v.id
    where v.product_id=p_product;
    v_result := v_result || jsonb_build_object('cost_summary',v_cost_summary);
  end if;
  if erp.has_permission('pricing.manage') then
    -- Summaries are per allowed list, never across currencies or unrelated lists.
    select coalesce(jsonb_agg(jsonb_build_object('price_list_id', rows.list_id,'uniform', rows.uniform,
      'known_count',rows.known_count) order by rows.list_id),'[]'::jsonb) into v_price_summary
    from (select pl.id list_id, count(*) filter(where vp.amount is not null) known_count,
      count(*)>0 and count(vp.amount)=count(*) and count(distinct (vp.amount,vp.currency_id))=1 uniform
      from public.price_lists pl cross join public.product_variants v
      left join lateral (select rp.amount,rp.currency_id from erp.resolve_price_core(v.id,pl.id,null,now()) rp) vp on true
      where v.product_id=p_product and pl.id in (select erp.allowed_price_list_ids(null,null))
      group by pl.id) rows;
    v_result := v_result || jsonb_build_object('price_summaries',v_price_summary);
  end if;
  return v_result;
exception when sqlstate 'ERP15' then
  -- Missing FX cannot make basic identity unavailable. No uniform price claim.
  return v_result;
end $$;
revoke all on function public.get_product_context(bigint) from public, anon;
grant execute on function public.get_product_context(bigint) to authenticated;
notify pgrst,'reload schema';
commit;
