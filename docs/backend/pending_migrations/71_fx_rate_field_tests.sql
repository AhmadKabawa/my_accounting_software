-- Run after FX-71. All fixtures, policy changes and postings roll back.
begin;

do $test$
declare
  v_admin uuid;
  v_limited uuid:=gen_random_uuid();
  v_key text:='FX71-'||substr(v_limited::text,1,8);
  v_email text:='fx71-'||v_limited||'@example.invalid';
  v_base bigint:=erp.base_currency_id();
  v_cur bigint; v_unquoted bigint; v_currency_code text;
  v_branch bigint; v_wh bigint; v_supplier bigint; v_party bigint;
  v_employee bigint; v_role bigint; v_product bigint; v_variant bigint; v_cost_variant bigint;
  v_rate_id bigint; v_invoice bigint; v_date date;
  v_header jsonb; v_unquoted_header jsonb; v_lines jsonb; v_out jsonb; v_quotes jsonb;
  v_case record; v_purchase public.purchase_invoices; v_cost public.cost_adjustments;
  v_original jsonb;
begin
  select to_jsonb(p) into v_original from public.purchase_invoices p where id=28;
  for v_admin in select u.id from public.users u join auth.users a on a.id=u.id where u.is_active order by u.id loop
    perform set_config('request.jwt.claim.sub',v_admin::text,true);
    perform set_config('request.jwt.claims',jsonb_build_object('sub',v_admin,'role','authenticated')::text,true);
    continue when not (erp.has_permission('settings.manage') and erp.has_permission('fx.rate.manage')
      and erp.has_permission('fx.rate.manual') and erp.has_permission('purchasing.create')
      and erp.has_permission('purchasing.post') and erp.has_permission('costs.manage'));
    select w.branch_id,w.id into v_branch,v_wh from public.warehouses w
    where w.warehouse_type='GENERAL' and w.is_active and w.is_sellable
      and erp.can_access_branch(w.branch_id,true)
      and exists(select 1 from public.financial_accounts f where f.branch_id=w.branch_id
        and f.is_active and f.currency_id=v_base and f.gl_account_id is not null)
    order by w.id limit 1;
    exit when found;
  end loop;
  if v_wh is null then raise exception 'FX-71 requires an authorized operator and receiving warehouse'; end if;
  v_date:=(now() at time zone coalesce(nullif(erp.get_setting('TIMEZONE',v_branch,v_admin),''),'UTC'))::date;
  select code into strict v_currency_code from unnest(array['XFR','XFY','XFZ']) as codes(code)
  where not exists(select 1 from public.currencies c where c.code=codes.code) limit 1;
  insert into public.currencies(code,name) values(v_currency_code,'FX-71 fixture currency') returning id into v_cur;
  select code into strict v_currency_code from unnest(array['XFR','XFY','XFZ']) as codes(code)
  where not exists(select 1 from public.currencies c where c.code=codes.code) limit 1;
  insert into public.currencies(code,name) values(v_currency_code,'FX-71 unquoted currency') returning id into v_unquoted;
  insert into public.exchange_rates(from_currency_id,to_currency_id,rate,buy_quote,book_quote,sell_quote,rate_date,is_approved,source,note)
  values(v_base,v_cur,143,142,143,144,now()-interval '1 minute',true,'manual','FX-71 fixture rates') returning id into v_rate_id;
  insert into public.parties(code,party_type,name) values(v_key,'COMPANY','FX-71 supplier') returning id into v_party;
  insert into public.suppliers(party_id,supplier_code,default_currency_id) values(v_party,v_key,v_cur) returning id into v_supplier;
  insert into public.products(name,slug,product_type_id)
    values(v_key,lower(v_key),(select product_type_id from public.products order by id limit 1)) returning id into v_product;
  insert into public.product_variants(product_id,sku,variant_key) values(v_product,v_key,v_key) returning id into v_variant;
  insert into public.products(name,slug,product_type_id)
    select v_key||'-C',lower(v_key)||'-c',product_type_id from public.products where id=v_product returning id into v_product;
  insert into public.product_variants(product_id,sku,variant_key)
    values(v_product,v_key||'-C',v_key||'-C') returning id into v_cost_variant;

  perform set_config('request.jwt.claim.sub','',true);
  perform set_config('request.jwt.claims','{}',true);
  insert into auth.users(id,aud,role,email,encrypted_password,email_confirmed_at,raw_app_meta_data,raw_user_meta_data)
    values(v_limited,'authenticated','authenticated',v_email,'',now(),'{"provider":"email","providers":["email"]}','{}');
  insert into public.parties(code,party_type,name) values(v_key||'-U','PERSON','FX-71 limited operator') returning id into v_party;
  insert into public.employees(party_id,employee_code,branch_id) values(v_party,v_key,v_branch) returning id into v_employee;
  insert into public.users(id,employee_id,username,email,is_active) values(v_limited,v_employee,lower(v_key),v_email,true);
  insert into public.roles(code,name,is_system_role,is_active) values(v_key,'FX-71 approved rates only',false,true) returning id into v_role;
  insert into public.role_permissions(role_id,permission_id)
    select v_role,id from public.permissions where code in ('purchasing.create','purchasing.post','costs.manage');
  insert into public.user_roles(user_id,role_id) values(v_limited,v_role);
  insert into public.user_branch_access(user_id,branch_id,can_view,can_operate) values(v_limited,v_branch,true,true);

  perform set_config('request.jwt.claim.sub',v_admin::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',v_admin,'role','authenticated')::text,true);
  perform public.set_fx_side_policy('COST_PURCHASE','BUY');
  if (public.get_purchase_fx_rate(v_cur,v_date,v_branch)->>'quote')::numeric is distinct from 142
    or public.get_cost_fx_quote(v_cur)->>'default_side' is distinct from 'BUY' then
    raise exception 'Purchase and cost did not use the BUY policy';
  end if;
  perform public.set_fx_side_policy('COST_PURCHASE','SELL');
  v_quotes:=public.get_purchase_fx_rate(v_cur,v_date,v_branch);
  if v_quotes->>'default_side' is distinct from 'SELL' or (v_quotes->>'quote')::numeric is distinct from 144
    or (v_quotes->>'buy_quote')::numeric is distinct from 142 or (v_quotes->>'book_quote')::numeric is distinct from 143
    or (v_quotes->>'sell_quote')::numeric is distinct from 144 or (v_quotes->>'rate_id')::bigint is distinct from v_rate_id
    or (v_quotes->>'max_deviation_percent')::numeric is distinct from 2
    or (v_quotes->>'min_quote')::numeric is distinct from 141.12 or (v_quotes->>'max_quote')::numeric is distinct from 146.88 then
    raise exception 'Incorrect operation quotes or bounds: %',v_quotes;
  end if;
  if public.get_cost_fx_quote(v_cur)->>'default_side' is distinct from 'SELL' then raise exception 'Cost did not follow policy change'; end if;
  v_header:=jsonb_build_object('supplier_id',v_supplier,'branch_id',v_branch,'currency_id',v_cur,'invoice_date',v_date);
  v_unquoted_header:=v_header||jsonb_build_object('currency_id',v_unquoted,'fx_selection',
    jsonb_build_object('side','MANUAL','quote',144,'rate_id',null));
  v_lines:=jsonb_build_array(jsonb_build_object('variant_id',v_variant,'warehouse_id',v_wh,'quantity',1,'unit_cost',1440));

  perform set_config('request.jwt.claim.sub',v_limited::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',v_limited,'role','authenticated')::text,true);
  if erp.has_permission('fx.rate.manual') then raise exception 'Limited fixture has manual FX permission'; end if;
  begin
    perform public.save_purchase_invoice_draft(null,v_unquoted_header,v_lines);
    raise exception 'Unprivileged operator saved a purchase without a reference';
  exception when sqlstate 'ERP16' then null;
  end;
  begin
    perform public.set_variant_cost(v_cost_variant,1440,v_unquoted,v_key,144,'MANUAL',null);
    raise exception 'Unprivileged operator saved a cost without a reference';
  exception when sqlstate 'ERP16' then null;
  end;
  for v_case in select * from (values('BUY',142::numeric),('BOOK',143),('SELL',144)) q(side,quote) loop
    if public.set_variant_cost(v_cost_variant,1440,v_cur,v_key,v_case.quote,v_case.side,null)
      is distinct from round(1440/v_case.quote,4) then raise exception 'Cost did not use selected side %',v_case.side; end if;
    select * into strict v_cost from public.cost_adjustments where reason=v_key and target_id=v_cost_variant order by id desc limit 1;
    if (v_cost.fx_quote,v_cost.fx_side,v_cost.fx_rate_id,v_cost.fx_manual_by) is distinct from
       (v_case.quote,v_case.side,v_rate_id,null::uuid) then raise exception 'Incorrect cost snapshot %',v_case.side; end if;
    v_out:=public.save_purchase_invoice_draft(null,v_header||jsonb_build_object('fx_selection',
      jsonb_build_object('side',v_case.side,'quote',v_case.quote,'rate_id',v_rate_id)),v_lines);
    v_invoice:=(v_out->>'invoice_id')::bigint;
    select * into strict v_purchase from public.purchase_invoices where id=v_invoice;
    if (v_purchase.fx_quote,v_purchase.fx_side,v_purchase.fx_rate_id,v_purchase.total_base,
        v_purchase.exchange_rate_set_by,v_purchase.exchange_rate_reason) is distinct from
       (v_case.quote,v_case.side,v_rate_id,round(1440/v_case.quote,4),null::uuid,null::text) then
      raise exception 'Incorrect purchase draft snapshot %',v_case.side;
    end if;
    -- Still post the originally approved selection when it differs from policy.
    v_out:=public.post_purchase_invoice(v_invoice);
    if (v_out->>'total_base')::numeric is distinct from round(1440/v_case.quote,4)
      or not exists(select 1 from public.purchase_invoices where id=v_invoice and doc_status='POSTED'
        and fx_side=v_case.side and fx_quote=v_case.quote and fx_rate_id=v_rate_id) then
      raise exception 'Posting did not retain approved side %',v_case.side;
    end if;
  end loop;
  begin
    perform public.save_purchase_invoice_draft(null,v_header||jsonb_build_object('fx_selection',
      jsonb_build_object('side','MANUAL','quote',146,'rate_id',v_rate_id)),v_lines);
    raise exception 'Limited operator saved a manual purchase quote';
  exception when sqlstate 'ERP16' then null;
  end;
  begin
    perform public.set_variant_cost(v_cost_variant,1440,v_cur,v_key,146,'MANUAL',null);
    raise exception 'Limited operator saved a manual cost quote';
  exception when sqlstate 'ERP16' then null;
  end;
  v_out:=public.save_purchase_invoice_draft(null,v_header||jsonb_build_object('fx_selection',
    jsonb_build_object('side','MANUAL','quote',142,'rate_id',v_rate_id)),v_lines);
  if not exists(select 1 from public.purchase_invoices where id=(v_out->>'invoice_id')::bigint
      and fx_side='BUY' and exchange_rate_set_by is null) then raise exception 'Typed approved BUY was classified as manual'; end if;
  v_out:=public.save_purchase_invoice_draft(null,v_header||jsonb_build_object('exchange_rate',1::numeric/144),v_lines);
  if not exists(select 1 from public.purchase_invoices where id=(v_out->>'invoice_id')::bigint
      and fx_quote=144 and fx_side='SELL' and exchange_rate_set_by is null) then raise exception 'Legacy purchase payload failed'; end if;

  perform set_config('request.jwt.claim.sub',v_admin::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',v_admin,'role','authenticated')::text,true);
  v_out:=public.save_purchase_invoice_draft(null,v_header||jsonb_build_object('fx_selection',
    jsonb_build_object('side','MANUAL','quote',146.88,'rate_id',v_rate_id)),v_lines);
  v_invoice:=(v_out->>'invoice_id')::bigint;
  if not exists(select 1 from public.purchase_invoices where id=v_invoice and fx_quote=146.88 and fx_side='SELL'
    and exchange_rate_set_by=v_admin and exchange_rate_reference_id=v_rate_id and exchange_rate_reason is null
    and exchange_rate_reference=1::numeric/144) then raise exception 'Manual purchase audit without reason failed'; end if;
  if (public.post_purchase_invoice(v_invoice)->>'total_base')::numeric is distinct from round(1440::numeric/146.88,4) then
    raise exception 'Manual purchase posting used a different quote';
  end if;
  perform public.set_variant_cost(v_cost_variant,1440,v_cur,v_key,141.12,'MANUAL',null);
  if not exists(select 1 from public.cost_adjustments where reason=v_key and fx_manual_by=v_admin
    and fx_quote=141.12 and fx_side='MANUAL' and fx_reference_quote=144 and fx_rate_id=v_rate_id and fx_reason is null) then
    raise exception 'Manual cost audit without reason failed';
  end if;
  for v_case in select value as quote from unnest(array[141.1199,146.8801]) v(value) loop
    begin
      perform public.save_purchase_invoice_draft(null,v_header||jsonb_build_object('fx_selection',
        jsonb_build_object('side','MANUAL','quote',v_case.quote,'rate_id',v_rate_id)),v_lines);
      raise exception 'Out-of-range purchase quote accepted';
    exception when sqlstate 'ERP15' then null;
    end;
    begin
      perform public.set_variant_cost(v_cost_variant,1440,v_cur,v_key,v_case.quote,'MANUAL',null);
      raise exception 'Out-of-range cost quote accepted';
    exception when sqlstate 'ERP15' then null;
    end;
  end loop;
  begin
    perform public.get_purchase_fx_rate(v_cur,v_date-1,v_branch);
    raise exception 'Quote lookup used a future rate for a backdated invoice';
  exception when sqlstate 'ERP15' then null;
  end;
  begin
    perform public.save_purchase_invoice_draft(null,v_unquoted_header-'fx_selection',v_lines);
    raise exception 'Missing reference implicitly became a manual rate';
  exception when sqlstate 'ERP15' then null;
  end;
  v_out:=public.save_purchase_invoice_draft(null,v_unquoted_header,v_lines);
  v_invoice:=(v_out->>'invoice_id')::bigint;
  if not exists(select 1 from public.purchase_invoices where id=v_invoice and fx_quote=144
    and fx_side='SELL' and fx_rate_id is null and exchange_rate_set_by=v_admin
    and exchange_rate_reference is null and exchange_rate_reference_id is null
    and exchange_rate_reason is null and fx_selection->>'side'='MANUAL') then
    raise exception 'Manual purchase without an approved reference lost audit data';
  end if;
  if (public.post_purchase_invoice(v_invoice)->>'total_base')::numeric is distinct from 10 then
    raise exception 'Posting did not use the unreferenced manual quote';
  end if;
  if public.set_variant_cost(v_cost_variant,1440,v_unquoted,v_key,144,'MANUAL',null)
    is distinct from 10 then raise exception 'Cost did not use the unreferenced manual quote'; end if;
  if not exists(select 1 from public.cost_adjustments where reason=v_key and fx_manual_by=v_admin
    and fx_quote=144 and fx_side='MANUAL' and fx_reference_quote is null and fx_rate_id is null
    and fx_book_quote is null and fx_reason is null and input_currency_id=v_unquoted) then
    raise exception 'Manual cost without an approved reference lost audit data';
  end if;
  if v_original is distinct from (select to_jsonb(p) from public.purchase_invoices p where id=28) then
    raise exception 'Historical purchase invoice changed';
  end if;
end
$test$;

rollback;
