-- Requires a seeded active auth-linked user. Run within BEGIN/ROLLBACK.
do $$
declare v_user uuid; v_branch bigint; v_usd bigint; v_syp bigint; v_result jsonb;
begin
  select id into strict v_usd from public.currencies where code='USD';
  select id into strict v_syp from public.currencies where code='SYP';
  select u.id into v_user from public.users u join auth.users a on a.id=u.id
    where u.is_active and exists(select 1 from public.user_branch_access a where a.user_id=u.id and (a.can_view or a.can_operate)) and not exists(select 1 from public.display_preferences d where d.scope_type='USER' and d.user_id=u.id)
    order by u.id limit 1;
  if v_user is null then raise exception 'No suitable fixture user for display precedence'; end if;
  perform set_config('request.jwt.claim.sub',v_user::text,true);
  v_result:=public.get_display_preferences(null);
  if v_result->>'scope'<>'GLOBAL' or (v_result->>'primary_currency_id')::bigint<>v_usd
    or (v_result->>'secondary_currency_id')::bigint<>v_syp then
    raise exception 'Global USD/SYP preferences failed: %',v_result;
  end if;
  select b.id into v_branch from public.branches b where erp.can_access_branch(b.id,false)
    and not exists(select 1 from public.display_preferences d where d.scope_type='BRANCH' and d.branch_id=b.id)
    order by b.id limit 1;
  if v_branch is null then raise exception 'No suitable fixture branch'; end if;
  insert into public.display_preferences(scope_type,branch_id,primary_currency_id,secondary_currency_id,display_mode,print_mode)
    values ('BRANCH',v_branch,v_syp,v_usd,'BOTH','DUAL');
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
  if erp.has_permission('settings.manage') then
    perform public.set_fx_side_policy('COST_PURCHASE','SELL');
    if erp.fx_side('COST_PURCHASE')<>'SELL' then raise exception 'Global policy not applied'; end if;
  else
    begin
      perform public.set_fx_side_policy('COST_PURCHASE','SELL');
      raise exception 'Unauthorized policy write accepted';
    exception when sqlstate 'ERP16' then null; end;
  end if;
end $$;
