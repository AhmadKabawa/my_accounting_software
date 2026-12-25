begin;
do $test$
declare
  v_user uuid;
  v_branch bigint;
  v_base bigint:=erp.base_currency_id();
  v_foreign bigint;
  v_rate_id bigint;
  v_legacy jsonb;
  v_explicit jsonb;
begin
  select usr.id,uba.branch_id into v_user,v_branch
  from public.users usr
  join public.user_roles ur on ur.user_id=usr.id
  join public.role_permissions rp on rp.role_id=ur.role_id
  join public.permissions p on p.id=rp.permission_id
  join public.user_branch_access uba on uba.user_id=usr.id and uba.can_operate
  where p.code='finance.payments' order by usr.created_at,uba.branch_id limit 1;
  select id into v_foreign from public.currencies
  where is_active and id<>v_base order by id limit 1;
  if v_user is null or v_foreign is null then
    raise exception 'FX-62 fixture missing: finance.payments user and foreign currency required';
  end if;
  perform set_config('request.jwt.claim.sub',v_user::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',v_user,'role','authenticated')::text,true);
  insert into public.exchange_rates(
    from_currency_id,to_currency_id,rate,buy_quote,book_quote,sell_quote,
    rate_date,is_approved,source,note
  ) values (
    v_base,v_foreign,162,160,162,165,
    timestamptz '2999-01-05 10:00:00+00',true,'manual','FX-62 compatibility'
  ) returning id into v_rate_id;
  v_legacy:=public.get_fx_rate(v_foreign,timestamptz '2999-01-05 11:00:00+00',v_branch);
  v_explicit:=public.fx_quote(v_foreign,'SELL',timestamptz '2999-01-05 11:00:00+00',v_branch);
  if (v_legacy->>'quote')::numeric<>162
     or v_legacy->>'side'<>'BOOK'
     or (v_legacy->>'exchange_rate')::numeric<>1::numeric/162 then
    raise exception 'FX-62 legacy RPC no longer returns book quote: %',v_legacy;
  end if;
  if (v_explicit->>'quote')::numeric<>165 or v_explicit->>'side'<>'SELL' then
    raise exception 'FX-62 explicit fx_quote side did not return sell quote: %',v_explicit;
  end if;
end
$test$;
rollback;
