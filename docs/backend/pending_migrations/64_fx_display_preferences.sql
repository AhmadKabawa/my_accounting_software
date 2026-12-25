-- FX phase 3: resolve display preferences; never rewrite documents.
-- Preflight: new functions only, and the phase-1 policy dependency is unchanged.
do $$
begin
  if md5(pg_get_functiondef('erp.fx_side(text)'::regprocedure)) <> 'c633887724fc0afb49c6c30f490716b6' then
    raise exception 'Unexpected live fx_side definition; review before applying';
  end if;
  if to_regprocedure('public.get_display_preferences(bigint)') is not null
    or to_regprocedure('public.set_user_display_preferences(bigint,bigint,text,text,bigint)') is not null
    or to_regprocedure('public.get_fx_side_policy()') is not null
    or to_regprocedure('public.set_fx_side_policy(text,text)') is not null then
    raise exception 'Unexpected existing FX preference RPC';
  end if;
end $$;

do $$
declare v_usd bigint; v_syp bigint;
begin
  select id into strict v_usd from public.currencies where code='USD' and is_base and is_active;
  select id into strict v_syp from public.currencies where code='SYP' and is_active;
  if not exists (select 1 from public.display_preferences where scope_type='GLOBAL') then
    raise exception 'Global display preferences must be seeded before this migration';
  end if;
  if exists (select 1 from public.display_preferences where scope_type='GLOBAL'
    and (primary_currency_id,secondary_currency_id) is distinct from (v_usd,v_syp)
    and (primary_currency_id,secondary_currency_id) is distinct from (v_syp,v_usd)) then
    raise exception 'Unexpected global display currencies; review before applying';
  end if;
  update public.display_preferences set primary_currency_id=v_usd, secondary_currency_id=v_syp
    where scope_type='GLOBAL' and primary_currency_id=v_syp and secondary_currency_id=v_usd;
end $$;

CREATE OR REPLACE FUNCTION public.get_display_preferences(p_branch_id bigint DEFAULT NULL)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO ''
AS $$
declare v_result jsonb;
begin
  if auth.uid() is null then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Authentication required');
  end if;
  if p_branch_id is not null and not erp.can_access_branch(p_branch_id,false) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Branch access required');
  end if;
  select jsonb_build_object(
      'scope',d.scope_type, 'primary_currency_id',d.primary_currency_id,
      'secondary_currency_id',d.secondary_currency_id,'display_mode',d.display_mode,
      'print_mode',d.print_mode) into v_result
  from public.display_preferences d
  where (d.scope_type='USER' and d.user_id=auth.uid())
     or (d.scope_type='BRANCH' and d.branch_id=p_branch_id)
     or d.scope_type='GLOBAL'
  order by case d.scope_type when 'USER' then 1 when 'BRANCH' then 2 else 3 end
  limit 1;
  if v_result is null then
    perform erp.raise_err('ERP22','INVALID_STATE','Display preferences are not configured');
  end if;
  return v_result || jsonb_build_object('currencies',(
    select coalesce(jsonb_agg(jsonb_build_object('id',c.id,'code',c.code,'name',c.name)
      order by c.code),'[]'::jsonb) from public.currencies c where c.is_active));
end $$;

CREATE OR REPLACE FUNCTION public.set_user_display_preferences(
  p_primary bigint,p_secondary bigint,p_display_mode text,p_print_mode text,
  p_branch_id bigint DEFAULT NULL)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $$
begin
  if auth.uid() is null then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Authentication required');
  end if;
  if p_branch_id is not null and not erp.can_access_branch(p_branch_id,false) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Branch access required');
  end if;
  if p_primary is null or p_primary=p_secondary
    or p_display_mode is null or p_display_mode not in ('PRIMARY_ONLY','PRIMARY_WITH_TOOLTIP','BOTH')
    or p_print_mode is null or p_print_mode not in ('SINGLE','DUAL')
    or (p_secondary is null and (p_display_mode<>'PRIMARY_ONLY' or p_print_mode<>'SINGLE'))
    or not exists(select 1 from public.currencies where id=p_primary and is_active)
    or (p_secondary is not null and not exists(select 1 from public.currencies where id=p_secondary and is_active)) then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid display preference');
  end if;
  insert into public.display_preferences(scope_type,user_id,primary_currency_id,secondary_currency_id,display_mode,print_mode)
    values ('USER',auth.uid(),p_primary,p_secondary,p_display_mode,p_print_mode)
  on conflict (user_id) where scope_type='USER' do update
    set primary_currency_id=excluded.primary_currency_id,secondary_currency_id=excluded.secondary_currency_id,
        display_mode=excluded.display_mode,print_mode=excluded.print_mode;
  return public.get_display_preferences(p_branch_id);
end $$;

CREATE OR REPLACE FUNCTION public.get_fx_side_policy()
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO ''
AS $$
begin
  if auth.uid() is null then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Authentication required');
  end if;
  return (select jsonb_object_agg(o.operation,erp.fx_side(o.operation))
    from unnest(array['SALE_PRICING','LOCAL_PRICE_IN_USD','RECEIPT_USD','RECEIPT_LOCAL',
      'PAYMENT_LOCAL','PAYMENT_USD','EXPENSE_SALARY','COST_PURCHASE','BOOK_VALUATION']) o(operation));
end $$;

CREATE OR REPLACE FUNCTION public.set_fx_side_policy(p_operation text,p_side text)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $$
declare v_operation text:=upper(btrim(coalesce(p_operation,'')));
begin
  if auth.uid() is null then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Authentication required');
  end if;
  perform erp.require_perm(array['settings.manage']);
  perform erp.fx_side(v_operation);
  if p_side is null or p_side not in ('BUY','SELL','BOOK') then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid FX side');
  end if;
  insert into public.settings(scope_type,setting_key,value_text)
    values ('GLOBAL','FX_SIDE_'||v_operation,p_side)
  on conflict (setting_key) where scope_type='GLOBAL' do update
    set value_text=excluded.value_text;
  return public.get_fx_side_policy();
end $$;

revoke all on function public.get_display_preferences(bigint) from public,anon;
revoke all on function public.set_user_display_preferences(bigint,bigint,text,text,bigint) from public,anon;
revoke all on function public.get_fx_side_policy() from public,anon;
revoke all on function public.set_fx_side_policy(text,text) from public,anon;
grant execute on function public.get_display_preferences(bigint) to authenticated;
grant execute on function public.set_user_display_preferences(bigint,bigint,text,text,bigint) to authenticated;
grant execute on function public.get_fx_side_policy() to authenticated;
grant execute on function public.set_fx_side_policy(text,text) to authenticated;
