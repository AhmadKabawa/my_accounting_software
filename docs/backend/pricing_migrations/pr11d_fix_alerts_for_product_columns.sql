do $m$
declare d text; n text;
begin
  d := pg_get_functiondef('public.get_price_alerts_for_product(bigint,bigint)'::regprocedure);
  n := replace(d, 'select pl.id, a.*', 'select pl.id, a.variant_id, a.product_id, a.sku, a.alert_type, a.status, a.effective_price, a.currency_id, a.fixed_amount, a.fixed_currency_id, a.rule_id, a.rule_price, a.difference, a.cost_base, a.margin_percent, a.min_margin_percent');
  if n = d then raise exception 'patch failed'; end if;
  execute n;
end $m$;