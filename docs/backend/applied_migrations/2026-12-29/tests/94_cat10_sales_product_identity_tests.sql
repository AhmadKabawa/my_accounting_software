-- Read-only verification in a disposable v59 database after applying migration 94.
-- Set sales.test.actor, sales.test.cash_sale and sales.test.posted_return first.
begin read only;
do $test$
declare
  actor uuid := nullif(current_setting('sales.test.actor', true), '')::uuid;
  sale bigint := nullif(current_setting('sales.test.cash_sale', true), '')::bigint;
  posted_return bigint := nullif(current_setting('sales.test.posted_return', true), '')::bigint;
  invoice_items jsonb;
  return_items jsonb;
  actual jsonb;
  expected jsonb;
begin
  if actor is null or sale is null or posted_return is null then
    raise exception 'Supply an authorized actor, its invoice, and a posted return in the test database';
  end if;
  if has_function_privilege('anon', 'public.get_sales_history_document(bigint,boolean)', 'execute')
    or has_function_privilege('anon', 'public.get_sale_return_context(bigint)', 'execute')
    or not has_function_privilege('authenticated', 'public.get_sales_history_document(bigint,boolean)', 'execute')
    or not has_function_privilege('authenticated', 'public.get_sale_return_context(bigint)', 'execute')
  then
    raise exception 'Unexpected sales read grants';
  end if;

  perform set_config('request.jwt.claim.sub', actor::text, true);
  perform set_config('request.jwt.claims', jsonb_build_object('sub', actor, 'role', 'authenticated')::text, true);

  invoice_items := (
    select jsonb_agg(jsonb_build_array(i.id, v.product_id, i.variant_id) order by i.id)
    from public.sale_items i
    join public.product_variants v on v.id=i.variant_id
    where i.sale_id=sale
  );
  return_items := (
    select jsonb_agg(jsonb_build_array(x.id, v.product_id, i.variant_id) order by x.id)
    from public.sales_returns r
    join public.sales_return_items x on x.sales_return_id=r.id
    join public.sale_items i on i.id=x.sale_item_id and i.sale_id=r.sale_id
    join public.product_variants v on v.id=i.variant_id
    where r.id=posted_return and r.sale_id=sale and r.status='POSTED'
  );
  if invoice_items is null or return_items is null then
    raise exception 'Fixtures must contain sale and posted return items for the same invoice';
  end if;

  for actual, expected in
    values (public.get_sales_history_document(sale, false)->'items', invoice_items),
      (public.get_sales_history_document(posted_return, true)->'items', return_items),
      (public.get_sale_return_context(sale)->'items', invoice_items)
  loop
    actual := (
      select jsonb_agg(jsonb_build_array(item->'id', item->'product_id', item->'variant_id') order by ord)
      from jsonb_array_elements(actual) with ordinality as items(item, ord)
    );
    if actual is distinct from expected then
      raise exception 'Unexpected sales item identities: % (expected %)', actual, expected;
    end if;
  end loop;
end
$test$;
rollback;
