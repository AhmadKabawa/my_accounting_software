begin;
do $test$
declare
  v_user uuid;
  v_branch bigint;
  v_base bigint:=erp.base_currency_id();
  v_foreign bigint;
  v_reverse_id bigint;
begin
  select usr.id,uba.branch_id into v_user,v_branch
  from public.users usr
  join public.user_roles ur on ur.user_id=usr.id
  join public.role_permissions rp on rp.role_id=ur.role_id
  join public.permissions p on p.id=rp.permission_id
  join public.user_branch_access uba on uba.user_id=usr.id and uba.can_operate
  where p.code='fx.rate.manage'
  order by usr.created_at,uba.branch_id limit 1;
  select id into v_foreign from public.currencies
  where is_active and id<>v_base order by id limit 1;
  if v_user is null or v_foreign is null then
    raise exception 'FX-61 fixture missing: manager and active foreign currency required';
  end if;
  perform set_config('request.jwt.claim.sub',v_user::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',v_user,'role','authenticated')::text,true);

  insert into public.exchange_rates(
    from_currency_id,to_currency_id,rate,rate_date,is_approved,source,note
  ) values (
    v_foreign,v_base,1::numeric/162,
    timestamptz '2999-01-04 12:00:00+00',true,'manual','FX-61 approved inverse history'
  ) returning id into v_reverse_id;

  if not exists(select 1 from public.v_exchange_rate_history
    where from_currency_id=v_base and to_currency_id=v_foreign) then
    raise exception 'FX-61 canonical history view omitted USD -> foreign currency';
  end if;
  if exists(select 1 from public.v_exchange_rate_history
    where from_currency_id<>v_base) then
    raise exception 'FX-61 canonical history view exposed inverse history';
  end if;
  if exists(select 1 from public.v_latest_approved_exchange_rates
    where from_currency_id<>v_base) then
    raise exception 'FX-61 latest view exposed inverse approved history';
  end if;
  if exists(select 1 from public.v_latest_approved_exchange_rates where id=v_reverse_id) then
    raise exception 'FX-61 inverse approved row was selected as an operational quote';
  end if;
end
$test$;
rollback;
