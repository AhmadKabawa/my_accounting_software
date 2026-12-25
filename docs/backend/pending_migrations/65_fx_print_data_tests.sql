-- Run within BEGIN/ROLLBACK. All invoice and product reads are read-only.
do $$
declare v_user uuid; v_usd bigint; v_syp bigint; v_q jsonb; v_expected numeric; v_value jsonb;
  v_at timestamptz:=now(); v_doc public.purchase_invoices; v_result jsonb;
begin
  select id into strict v_usd from public.currencies where code='USD';
  select id into strict v_syp from public.currencies where code='SYP';
  v_q:=erp.fx_quote(v_syp,erp.fx_side('SALE_PRICING'),v_at,null);
  v_expected:=erp.round_currency(10*(v_q->>'quote')::numeric,v_syp);
  v_value:=erp.fx_print_amount(10,v_usd,v_syp,v_at,null);
  if (v_value->>'amount')::numeric<>v_expected or v_value->>'approximate'<>'true'
    or v_value->>'target_rate_at' is null then raise exception 'Print conversion mismatch'; end if;
  v_value:=erp.fx_print_amount(10,v_usd,v_usd,v_at,null);
  if v_value->>'approximate'<>'false' or (v_value->>'amount')::numeric<>10 then
    raise exception 'Native print amount must stay exact'; end if;
  for v_user in select u.id from public.users u join auth.users a on a.id=u.id where u.is_active loop
    perform set_config('request.jwt.claim.sub',v_user::text,true);
    if erp.has_permission('costs.view') and erp.has_any_permission(array['purchasing.view','purchasing.create','purchasing.post','accounting.view','reports.view','finance.view']) then
      select * into v_doc from public.purchase_invoices where doc_status='POSTED'
        and erp.can_access_branch(branch_id,false) order by id limit 1;
      exit when v_doc.id is not null;
    end if;
  end loop;
  if v_doc.id is null then raise exception 'No posted purchase fixture accessible to a cost viewer'; end if;
  v_result:=public.get_purchase_invoice_print_data_fx(v_doc.id,array[v_doc.currency_id]);
  if (v_result#>>'{totals,0,amount}')::numeric<>v_doc.total_amount
      or v_result#>>'{totals,0,approximate}'<>'false' then raise exception 'Native purchase total changed'; end if;
  v_result:=public.get_purchase_invoice_print_data_fx(v_doc.id,array[v_usd]);
  if (v_result#>>'{totals,0,amount}')::numeric<>v_doc.total_base then
    raise exception 'Historical USD total must use stored accounting amount'; end if;
  if to_jsonb(v_doc) is distinct from (select to_jsonb(p) from public.purchase_invoices p where p.id=v_doc.id) then
    raise exception 'Print modified a historical source document'; end if;
end $$;
