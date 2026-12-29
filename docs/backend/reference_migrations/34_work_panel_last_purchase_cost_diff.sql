-- B2 READ ONLY: preview the exact posted invoice calculation, including both discounts.
-- No update; historical last-purchase data must not be changed before pricing/report review.
with proposed as (
  select vc.variant_id, vc.last_purchase_cost as before_cost, latest.cost as after_cost,
         latest.posted_at as after_timestamp
  from public.variant_costs vc
  left join lateral (
    select round(round((round(i.quantity*i.unit_cost,4)-i.discount-
      case when p.subtotal>0 then round(p.discount*(round(i.quantity*i.unit_cost,4)-i.discount)/p.subtotal,4) else 0 end
      )/i.quantity,4)*p.exchange_rate,4) as cost,p.posted_at
    from public.purchase_invoice_items i join public.purchase_invoices p on p.id=i.purchase_invoice_id
    where p.doc_status='POSTED' and i.variant_id=vc.variant_id and i.quantity>0
    order by p.posted_at desc nulls last,p.id desc,i.id desc limit 1
  ) latest on true
)
select * from proposed where before_cost is distinct from after_cost order by variant_id;
