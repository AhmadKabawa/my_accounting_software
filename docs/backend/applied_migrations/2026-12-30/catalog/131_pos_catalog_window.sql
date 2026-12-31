-- mgtkjmkaydqrugvhplci test only. Uses 125 ephemeral products and consumes sequences.
begin;
set local statement_timeout='35s';
set local lock_timeout='2s';
do $window$
declare
  actor uuid; cashier uuid; terminal bigint; branch bigint; list_id bigint; ccy bigint;
  type_id bigint; tag text:='win131_'||left(replace(gen_random_uuid()::text,'-',''),12);
  expected bigint[]; pages bigint[]:='{}'; ids bigint[]; favorites bigint[];
  started timestamptz; page_ms numeric[]:='{}'; filtered_ms numeric[]:='{}';
begin
  select u.id into strict actor from public.users u join public.user_roles ur on ur.user_id=u.id
    join public.roles r on r.id=ur.role_id
    where r.code='SUPER_ADMIN' and r.is_active and u.is_active order by u.id limit 1;
  select t.id,t.branch_id,s.cashier_user_id into strict terminal,branch,cashier
    from public.pos_sessions s join public.pos_terminals t on s.pos_terminal_id=t.id
    join public.user_pos_terminals u on u.user_id=s.cashier_user_id and u.pos_terminal_id=t.id
    where t.is_active and s.status='OPEN' order by t.id limit 1;
  perform set_config('request.jwt.claim.sub',actor::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
  set local role authenticated;
  select t.id into strict type_id from public.product_types t
    where not exists(select from public.product_type_option_sets o where o.product_type_id=t.id and o.is_required)
      and not exists(select from public.product_type_attributes a where a.product_type_id=t.id and a.is_required)
    order by t.id limit 1;
  with fixture as (
    insert into public.products(name,slug,product_type_id)
    select tag||lpad(i::text,3,'0'),tag||lpad(i::text,3,'0'),type_id
      from generate_series(1,125) n(i) returning id,slug
  )
  insert into public.product_variants(product_id,sku) select id,upper(slug) from fixture order by id;
  set constraints all immediate;
  select array_agg(id order by name,id) into expected from public.products where starts_with(slug,tag);
  if cardinality(expected) is distinct from 125 then raise exception 'Unexpected fixture size'; end if;
  update public.products set status='published' where id=any(expected) and status='draft';
  reset role;
  perform set_config('request.jwt.claim.sub',cashier::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',cashier,'role','authenticated')::text,true);
  select l.id,l.currency_id into strict list_id,ccy from public.price_lists l
    join erp.allowed_price_list_ids(branch,terminal) a(id) on l.id=a.id
    order by l.is_default desc,l.id limit 1;
  set local role authenticated;
  for i in 0..2 loop
    started:=clock_timestamp();
    select array_agg(product_id) into ids from public.pos_catalog_products(terminal,list_id,ccy,tag,null,false,'NAME',60,60*i);
    page_ms:=array_append(page_ms,round(extract(epoch from clock_timestamp()-started)*1000,2));
    pages:=pages||ids;
  end loop;
  if pages is distinct from expected then raise exception 'Incorrect ordinary page membership or order'; end if;
  favorites:=array[expected[125],expected[61],expected[121],expected[125]];
  for i in 0..2 loop
    started:=clock_timestamp();
    select array_agg(product_id) into ids from public.pos_catalog_favorite_products(
      terminal,list_id,ccy,favorites,tag,null,false,'NAME',1,i);
    filtered_ms:=array_append(filtered_ms,round(extract(epoch from clock_timestamp()-started)*1000,2));
    if ids is distinct from array[(array[expected[61],expected[121],expected[125]])[1+i]] then
      raise exception 'Favorites paged before filtering';
    end if;
  end loop;
  if exists(select from public.pos_catalog_favorite_products(terminal,list_id,ccy,favorites,tag,null,true))
    then raise exception 'Availability filter included fixture without stock'; end if;
  reset role;
  perform set_config('closeout.metrics',jsonb_build_object('ordinary_ms',page_ms,'filtered_ms',filtered_ms)::text,true);
end $window$;
select current_setting('closeout.metrics')::jsonb as passed;
rollback;
