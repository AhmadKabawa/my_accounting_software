-- اختبار انحدار B-73 (SQL مُحاكى بدور authenticated لمدير النظام؛ ليس REST). ينتهي بـRAISE فيُلغى كل شيء.
do $t$
declare
  r text := E'\n'; su uuid := 'e509914b-a309-4da1-8dab-210860c32e35';
  sc record; inv bigint; res jsonb; sm numeric; led numeric; tb numeric; jd numeric; jc numeric; ok boolean;
begin
  for sc in select * from (values
    ('A item-only   ', 100::numeric,   0::numeric, 900::numeric,  0::numeric, 900::numeric, 900::numeric),
    ('B header-only ',   0,           0,          1000,          50,          950,          950),
    ('C both        ', 100,           0,           900,          50,          850,          850),
    ('D both+tax    ', 100,          90,           900,          50,          940,          850)
  ) as v(name, item_disc, tax, sub, disc, total, exp_inventory) loop
    begin
      perform set_config('request.jwt.claims', json_build_object('sub',su::text,'role','authenticated')::text, true);
      set local role authenticated;
      insert into public.purchase_invoices(supplier_id,branch_id,currency_id,invoice_date,subtotal,discount,tax,total_amount)
        values (2,1,1,current_date,sc.sub,sc.disc,sc.tax,sc.total) returning id into inv;
      insert into public.purchase_invoice_items(purchase_invoice_id,variant_id,warehouse_id,quantity,unit_cost,discount,tax_amount,total_cost)
        values (inv,5,1,10,100,sc.item_disc,sc.tax,0);
      res := public.post_purchase_invoice(inv);
      reset role;
      select sum(quantity*unit_cost) into sm from public.stock_movements where reference_type='PURCHASE' and reference_id=inv;
      select sum(credit) into led from public.party_ledger_entries where source_type='PURCHASE' and source_id=inv;
      select total_base into tb from public.purchase_invoices where id=inv;
      select sum(l.debit), sum(l.credit) into jd, jc from public.journal_entry_lines l join public.journal_entries e on e.id=l.journal_entry_id where e.source_type='PURCHASE' and e.source_id=inv;
      ok := (res->>'inventory_value')::numeric = sc.exp_inventory and sm = sc.exp_inventory and led = sc.total and tb = sc.total and jd = jc and jc = sc.total;
      r := r || format('%s inventory=%s stock=%s ledger=%s base=%s journal D=%s C=%s (expect inv=%s total=%s) -> %s', sc.name, res->>'inventory_value', sm, led, tb, jd, jc, sc.exp_inventory, sc.total, case when ok then 'PASS' else 'FAIL' end) || E'\n';
    exception when others then reset role; r := r || format('%s ERROR sqlstate=%s msg=%s -> FAIL', sc.name, sqlstate, sqlerrm) || E'\n'; end;
  end loop;
  -- E: subtotal إجمالي قبل خصم البند يجب أن يُرفض ERP22 ولا يُرحَّل
  begin
    perform set_config('request.jwt.claims', json_build_object('sub',su::text,'role','authenticated')::text, true);
    set local role authenticated;
    insert into public.purchase_invoices(supplier_id,branch_id,currency_id,invoice_date,subtotal,discount,tax,total_amount) values (2,1,1,current_date,1000,150,0,850) returning id into inv;
    insert into public.purchase_invoice_items(purchase_invoice_id,variant_id,warehouse_id,quantity,unit_cost,discount,tax_amount,total_cost) values (inv,5,1,10,100,100,0,0);
    perform public.post_purchase_invoice(inv);
    reset role; r := r || 'E gross subtotal -> FAIL (posted)' || E'\n';
  exception when others then reset role; r := r || format('E gross subtotal sqlstate=%s -> %s', sqlstate, case when sqlstate='ERP22' then 'PASS' else 'FAIL' end) || E'\n'; end;
  raise exception 'B73_TEST_RESULT%', r;
end $t$;
