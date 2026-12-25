-- Use a fresh actor so existing user preferences cannot mask either fallback.
begin;
do $$
declare
  v_user uuid:=gen_random_uuid();
  v_code text:='FX64-'||substr(v_user::text,1,8);
  v_email text:='fx64-'||v_user||'@example.invalid';
  v_party bigint; v_employee bigint; v_role bigint; v_branch bigint;
  v_usd bigint; v_syp bigint; v_result jsonb;
  v_new_purchase_side text;
begin
  select id into strict v_usd from public.currencies where code='USD';
  select id into strict v_syp from public.currencies where code='SYP';
  select id into v_branch from public.branches where is_active order by id limit 1;
  if v_branch is null then raise exception 'No suitable fixture branch'; end if;
  insert into auth.users(id,aud,role,email,encrypted_password,email_confirmed_at,
    raw_app_meta_data,raw_user_meta_data)
    values (v_user,'authenticated','authenticated',v_email,'',now(),
      '{"provider":"email","providers":["email"]}'::jsonb,'{}'::jsonb);
  insert into public.parties(code,party_type,name)
    values (v_code,'PERSON','FX-64 test employee') returning id into v_party;
  insert into public.employees(party_id,employee_code,branch_id)
    values (v_party,v_code,v_branch) returning id into v_employee;
  insert into public.users(id,employee_id,username,email,is_active)
    values (v_user,v_employee,lower(v_code),v_email,true);
  insert into public.user_branch_access(user_id,branch_id,can_view,can_operate)
    values (v_user,v_branch,true,false);
  perform set_config('request.jwt.claim.sub',v_user::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',v_user,'role','authenticated')::text,true);
  v_result:=public.get_display_preferences(null);
  if v_result->>'scope'<>'GLOBAL' or (v_result->>'primary_currency_id')::bigint<>v_usd
    or (v_result->>'secondary_currency_id')::bigint<>v_syp then
    raise exception 'Global USD/SYP preferences failed: %',v_result;
  end if;
  insert into public.display_preferences(scope_type,branch_id,primary_currency_id,secondary_currency_id,display_mode,print_mode)
    values ('BRANCH',v_branch,v_syp,v_usd,'BOTH','DUAL')
    on conflict (branch_id) where scope_type='BRANCH' do update set
      primary_currency_id=excluded.primary_currency_id,secondary_currency_id=excluded.secondary_currency_id,
      display_mode=excluded.display_mode,print_mode=excluded.print_mode;
  v_result:=public.get_display_preferences(v_branch);
  if v_result->>'scope'<>'BRANCH' or v_result->>'display_mode'<>'BOTH' then raise exception 'Branch precedence failed'; end if;
  v_result:=public.set_user_display_preferences(v_usd,v_syp,'PRIMARY_ONLY','SINGLE',v_branch);
  if v_result->>'scope'<>'USER' or v_result->>'display_mode'<>'PRIMARY_ONLY' then raise exception 'User precedence failed'; end if;
  v_result:=public.set_user_display_preferences(v_syp,v_usd,'PRIMARY_WITH_TOOLTIP','DUAL',v_branch);
  if v_result->>'scope'<>'USER' or v_result->>'display_mode'<>'PRIMARY_WITH_TOOLTIP'
    or (v_result->>'primary_currency_id')::bigint<>v_syp then raise exception 'User upsert failed'; end if;
  begin
    perform public.set_user_display_preferences(v_usd,v_usd,'BOTH','DUAL',v_branch);
    raise exception 'Duplicate currency accepted';
  exception when sqlstate 'ERP22' then null; end;
  v_result:=public.get_fx_side_policy();
  if not (v_result ?& array['SALE_PRICING','LOCAL_PRICE_IN_USD','RECEIPT_USD','RECEIPT_LOCAL','PAYMENT_LOCAL','PAYMENT_USD','EXPENSE_SALARY','COST_PURCHASE','BOOK_VALUATION']) then
    raise exception 'Missing operation policy';
  end if;
  v_new_purchase_side:=case when erp.fx_side('COST_PURCHASE')='SELL' then 'BUY' else 'SELL' end;
  begin
    perform public.set_fx_side_policy('COST_PURCHASE',v_new_purchase_side);
    raise exception 'Unauthorized policy write accepted';
  exception when sqlstate 'ERP16' then null; end;
  perform set_config('request.jwt.claim.sub','',true);
  perform set_config('request.jwt.claims','{}',true);
  insert into public.roles(code,name,is_system_role,is_active)
    values (v_code,'FX-64 settings manager',false,true) returning id into v_role;
  insert into public.role_permissions(role_id,permission_id)
    values (v_role,(select id from public.permissions where code='settings.manage'));
  insert into public.user_roles(user_id,role_id) values (v_user,v_role);
  perform set_config('request.jwt.claim.sub',v_user::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',v_user,'role','authenticated')::text,true);
  perform public.set_fx_side_policy('COST_PURCHASE',v_new_purchase_side);
  if erp.fx_side('COST_PURCHASE') is distinct from v_new_purchase_side then
    raise exception 'Global policy not applied';
  end if;
end $$;
rollback;
