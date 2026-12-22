-- B2 PROPOSAL ONLY: DO NOT RUN until the consumer and before/after report is approved.
-- Guard against source drift; preserve all valuation/journal behavior.
begin;
do $patch$
declare v_source text; v_new text;
begin
  v_source := pg_get_functiondef('public.set_variant_cost(bigint,numeric,bigint,text)'::regprocedure);
  if strpos(v_source,'(variant_id, currency_id, average_cost, last_purchase_cost)')=0
     or strpos(v_source,'values (p_variant, erp.base_currency_id(), v_new, v_new)')=0
     or strpos(v_source,',
         last_purchase_cost = excluded.last_purchase_cost')=0 then
    raise exception 'B2 source drift: inspect current set_variant_cost before patch';
  end if;
  v_new := replace(v_source,'(variant_id, currency_id, average_cost, last_purchase_cost)',
    '(variant_id, currency_id, average_cost)');
  v_new := replace(v_new,'values (p_variant, erp.base_currency_id(), v_new, v_new)',
    'values (p_variant, erp.base_currency_id(), v_new)');
  v_new := replace(v_new,',
         last_purchase_cost = excluded.last_purchase_cost','');
  -- Cost adjustment reports accounting old average, not policy-dependent LAST.
  v_new := replace(v_new,'v_old     := public.resolve_cost(p_variant);','v_old     := erp.variant_cost_base(p_variant);');
  if v_new ilike '%last_purchase_cost = excluded.last_purchase_cost%' then raise exception 'B2 incomplete patch'; end if;
  execute v_new;
end $patch$;
-- The deployed set_model_cost calls set_variant_cost; no second writer to patch.
-- Backfill exact formula of post_purchase_invoice, including FX, line and header discounts.
with proposed as (
  select vc.variant_id, latest.cost
  from public.variant_costs vc left join lateral (
    select round(round((round(i.quantity*i.unit_cost,4)-i.discount-
      case when p.subtotal>0 then round(p.discount*(round(i.quantity*i.unit_cost,4)-i.discount)/p.subtotal,4) else 0 end
      )/i.quantity,4)*p.exchange_rate,4) as cost
    from public.purchase_invoice_items i join public.purchase_invoices p on p.id=i.purchase_invoice_id
    where p.doc_status='POSTED' and i.variant_id=vc.variant_id and i.quantity>0
    order by p.posted_at desc nulls last,p.id desc,i.id desc limit 1
  ) latest on true
)
update public.variant_costs vc set last_purchase_cost=p.cost from proposed p
where vc.variant_id=p.variant_id and vc.last_purchase_cost is distinct from p.cost;
commit;
