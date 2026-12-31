-- mgtkjmkaydqrugvhplci test only. Sequence gaps are possible.
-- Isolated inserts/updates avoid the writer's scheduled-price removal path.
begin;
set local statement_timeout='20s';
set local lock_timeout='2s';
do $price$
declare
  actor uuid; type_id bigint; item bigint; variant bigint; price bigint; list_id bigint; ccy bigint;
  other_ccy bigint; tag text:='p129_'||left(replace(gen_random_uuid()::text,'-',''),16);
  preview record; event1 record; event2 record; resolved numeric; detail text; tiny numeric;
  tiny_saved numeric; tiny_resolved numeric; tiny_result text:='accepted'; overflow_state text:='accepted'; invalid numeric;
begin
  select u.id into strict actor from public.users u join public.user_roles ur on ur.user_id=u.id
    join public.roles r on r.id=ur.role_id
    where r.code='SUPER_ADMIN' and r.is_active and u.is_active order by u.id limit 1;
  select l.id,c.id into strict list_id,ccy from public.price_lists l join public.currencies c on c.id=l.currency_id
    where l.is_active and c.is_active and c.decimal_places=2 and c.rounding_increment=0
    order by l.is_default desc,l.id limit 1;
  select id into strict other_ccy from public.currencies where is_active and id<>ccy order by id limit 1;
  perform set_config('request.jwt.claim.sub',actor::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
  set local role authenticated;
  select t.id into strict type_id from public.product_types t
    where not exists(select from public.product_type_option_sets o where o.product_type_id=t.id and o.is_required)
    order by t.id limit 1;
  insert into public.products(name,slug,product_type_id) values(tag,tag,type_id) returning id into item;
  insert into public.product_variants(product_id,sku) values(item,upper(tag)) returning id into variant;
  set constraints all immediate;

  select * into strict preview from public.preview_manual_variant_price(array[variant,variant],list_id,17.23495);
  if preview.proposed_amount is distinct from 17.24 or preview.as_of is distinct from now()
    or preview.currency_id is distinct from ccy or preview.current_amount is not null
    or preview.difference_amount is not null or exists(select from public.variant_prices where variant_id=variant)
    then raise exception 'Missing current price or precision boundary mismatch'; end if;
  insert into public.variant_prices(variant_id,price_list_id,currency_id,amount,valid_from,price_source,created_by)
    values(variant,list_id,ccy,17.23495,now()-interval '1 minute','manual',actor) returning id into price;
  select d.amount into strict resolved from public.resolve_price_detail(variant,list_id,ccy) d;
  if resolved is distinct from preview.proposed_amount then raise exception 'Same currency mismatch'; end if;

  select * into strict preview from public.preview_manual_variant_price(array[variant],list_id,1234.56795,other_ccy);
  if preview.current_amount is distinct from resolved or preview.difference_amount is distinct from preview.proposed_amount-resolved
    then raise exception 'Current or delta out of sync'; end if;
  update public.variant_prices set amount=1234.56795,currency_id=other_ccy where id=price;
  select d.amount into strict resolved from public.resolve_price_detail(variant,list_id,ccy) d;
  if resolved is distinct from preview.proposed_amount then raise exception 'FX price mismatch'; end if;
  select * into strict event1 from public.list_variant_price_history(item,variant,list_id,null,1);
  if event1.operation is distinct from 'UPDATE' or event1.old_amount is distinct from '17.2350'
    or event1.new_amount is distinct from '1234.5680' or event1.old_currency_id is distinct from ccy
    or event1.new_currency_id is distinct from other_ccy or event1.actor_username is null
    then raise exception 'Price audit event mismatch'; end if;

  -- A new event arrives between page reads. Continue from the older cursor, then refresh.
  update public.variant_prices set amount=31.0001,currency_id=ccy where id=price;
  update public.variant_prices set valid_to=now()+interval '1 day' where id=price;
  select * into strict event2 from public.list_variant_price_history(item,variant,list_id,event1.audit_id,1);
  if event2.operation is distinct from 'CREATE' or event2.old_amount is not null
    or event2.new_amount is distinct from '17.2350' or event2.audit_id>=event1.audit_id
    or (select count(*) from public.list_variant_price_history(item))<>3
    or (select h.new_amount from public.list_variant_price_history(item,variant,list_id,null,1) h) is distinct from '31.0001'
    or exists(select from public.list_variant_price_history(item,variant,list_id,event2.audit_id,1))
    then raise exception 'History cursor or refresh mismatch'; end if;
  select * into strict preview from public.preview_manual_variant_price(array[variant],list_id,17.23494);
  if preview.current_amount is distinct from 31.00 or preview.proposed_amount is distinct from 17.23 then
    raise exception 'Preview was stale or rounded the lower boundary incorrectly'; end if;

  foreach invalid in array array['NaN'::numeric,'Infinity'::numeric,'-Infinity'::numeric,0,-1,null] loop
    begin
      perform 1 from public.preview_manual_variant_price(array[variant],list_id,invalid);
      raise exception 'Invalid amount accepted';
    exception when sqlstate 'ERP22' then null;
    end;
  end loop;
  begin
    perform 1 from public.list_variant_price_history(item,variant,list_id,null,101);
    raise exception 'Oversized page accepted';
  exception when sqlstate 'ERP22' then
    get stacked diagnostics detail=pg_exception_detail;
    if detail is distinct from 'PRICE_HISTORY_SCOPE_INVALID' then raise; end if;
  end;
  select proposed_amount into strict tiny from public.preview_manual_variant_price(array[variant],list_id,0.00001);
  begin
    update public.variant_prices set amount=0.00001 where id=price returning amount into strict tiny_saved;
    select d.amount into strict tiny_resolved from public.resolve_price_detail(variant,list_id,ccy) d;
  exception when check_violation then tiny_result:=sqlstate;
  end;
  begin
    perform 1 from public.preview_manual_variant_price(array[variant],list_id,10000000000000000);
  exception when numeric_value_out_of_range or sqlstate 'ERP22' then overflow_state:=sqlstate;
  end;
  reset role;
  perform set_config('closeout.price',jsonb_build_object('tiny_preview',tiny,'tiny_write',tiny_result,
    'tiny_stored',tiny_saved,'tiny_resolved',tiny_resolved,'overflow_preview',overflow_state)::text,true);
end $price$;
select current_setting('closeout.price')::jsonb as boundary_observations;
rollback;
