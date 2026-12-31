-- Approved test project mgtkjmkaydqrugvhplci only. Read-only SQL simulation.
-- Use a real open shift without touching its data. No registered DDL is run.
begin transaction isolation level repeatable read read only;
set local statement_timeout='45s';
do $parity$
declare
  terminal bigint; branch bigint; actor uuid; list_id bigint; ccy bigint;
  target bigint; code text; cat bigint; mode text; in_stock boolean;
  offset_n int; cases int:=0; expected jsonb; actual jsonb; unfiltered jsonb;
  sample record; started timestamptz; legacy_ms numeric[]:='{}'; favorite_ms numeric[]:='{}';
begin
  select t.id,t.branch_id,s.cashier_user_id into strict terminal,branch,actor
  from public.pos_sessions s join public.pos_terminals t on s.pos_terminal_id=t.id
  join public.user_pos_terminals u on u.user_id=s.cashier_user_id and u.pos_terminal_id=t.id
  where t.is_active and s.status='OPEN' order by t.id limit 1;
  perform set_config('request.jwt.claim.sub',actor::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
  select l.id,l.currency_id into strict list_id,ccy from public.price_lists l
    join erp.allowed_price_list_ids(branch,terminal) a(id) on l.id=a.id
    order by l.is_default desc,l.id limit 1;
  select v.barcode into strict code from erp.pos_catalog_variant_rows58(terminal,list_id,ccy) v
    where v.barcode is not null order by v.variant_id limit 1;
  select pc.category_id into strict cat from public.product_categories pc
    join erp.pos_catalog_variant_rows58(terminal,list_id,ccy) v using(product_id)
    order by pc.category_id limit 1;

  -- Independently aggregate the pre-131 contract from the shared 58 variant helper.
  -- Build the expected result as a privileged reader, then call both RPCs as authenticated.
  for sample in
    select ''::text needle,null::bigint category,k.sort,k.stock,n.page_offset
    from (values ('NAME',false),('BEST_SELLING',false),('NAME',true)) k(sort,stock)
      cross join (values(0),(2),(4),(6)) n(page_offset)
    union all select code,null,'NAME',false,0
    union all select '',cat,'NAME',false,0
  loop
    mode:=sample.sort; in_stock:=sample.stock; offset_n:=sample.page_offset;
    with v as materialized (
      select r.*,exists(select from public.barcodes b where b.variant_id=r.variant_id
        and b.is_active and b.barcode=sample.needle) as hit
      from erp.pos_catalog_variant_rows58(terminal,list_id,ccy) r
    ), totals as (
      select product_id,min(name) title,min(image) picture,min(price)::text lo,max(price)::text hi,
        sum(available)::text stock,count(*) n,case when count(*)=1 then min(variant_id) end single_id,
        case when sample.needle<>'' and count(*) filter(where hit)=1
          then min(variant_id) filter(where hit) end matched_id
      from v group by product_id
      having (not in_stock or sum(available)>0) and
        bool_or(hit or strpos(lower(name),lower(sample.needle))>0 or strpos(lower(sku),lower(sample.needle))>0)
    ), page as (
      select g.product_id,g.title as name,
        (select c.id from public.categories c join public.product_categories pc on c.id=pc.category_id
         where pc.product_id=g.product_id and c.is_active and (sample.category is null or c.id=sample.category)
         order by pc.is_primary desc,c.id limit 1) category_id,
        g.picture as image,g.lo price_min,g.hi price_max,g.stock available,g.n variant_count,
        g.single_id single_variant_id,g.matched_id matched_variant_id
      from totals g where sample.category is null or exists(select from public.product_categories pc
        where pc.product_id=g.product_id and pc.category_id=sample.category)
      order by case when mode='BEST_SELLING' then coalesce((
        select sum(si.quantity) from public.sale_items si join public.sales s on s.id=si.sale_id
        join public.product_variants pv on pv.id=si.variant_id
        where pv.product_id=g.product_id and s.doc_status='POSTED' and s.branch_id=branch
          and s.sale_date>=now()-interval '30 days'),0) end desc,g.title,g.product_id
      limit 2 offset offset_n
    ) select jsonb_agg(page) into expected from page;

    set local role authenticated;
    started:=clock_timestamp();
    select jsonb_agg(r) into actual from public.pos_catalog_products(terminal,list_id,ccy,
      sample.needle,sample.category,in_stock,mode,2,offset_n) r;
    legacy_ms:=array_append(legacy_ms,round(extract(epoch from clock_timestamp()-started)*1000,2));
    select jsonb_agg(r) into unfiltered from public.pos_catalog_favorite_products(terminal,list_id,ccy,
      null,sample.needle,sample.category,in_stock,mode,2,offset_n) r;
    if actual is distinct from expected or actual is distinct from unfiltered then
      raise exception 'Ordinary POS payload mismatch at case %',cases+1;
    end if;
    if mode='NAME' and not in_stock and offset_n=2 then target:=(actual->0->>'product_id')::bigint; end if;
    cases:=cases+1;
    reset role;
  end loop;

  if target is null then raise exception 'A later-page product is required'; end if;
  set local role authenticated;
  for i in 1..5 loop
    started:=clock_timestamp();
    if (select product_id from public.pos_catalog_favorite_products(terminal,list_id,ccy,
      array[target,target],'',null,false,'NAME',1,0)) is distinct from target then
      raise exception 'Later favorite missing';
    end if;
    favorite_ms:=array_append(favorite_ms,round(extract(epoch from clock_timestamp()-started)*1000,2));
  end loop;
  if exists(select from public.pos_catalog_favorite_products(terminal,list_id,ccy,'{}','',null,false))
    or exists(select from public.pos_catalog_favorite_products(terminal,list_id,ccy,
      array[target,target],'',null,false,'NAME',1,1)) then raise exception 'Empty or duplicate favorite leaked'; end if;
  begin
    perform 1 from public.pos_catalog_products(terminal,list_id,ccy,p_sort=>'INVALID');
    raise exception 'Unknown sort was accepted';
  exception when sqlstate 'ERP22' then null;
  end;
  reset role;
  perform set_config('closeout.metrics',jsonb_build_object('ordered_cases',cases,'ordinary_ms',legacy_ms,
    'filtered_ms',favorite_ms)::text,true);
end $parity$;
select current_setting('closeout.metrics')::jsonb as passed;
rollback;
