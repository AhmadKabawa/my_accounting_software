-- Optional, explicitly approved TEST database only. No posted journal,
-- payment, stock or customer-debt mutations. Idempotent by TEST markers.
begin;
do $$
declare admin uuid; terminal public.pos_terminals; cur public.currencies;
  bank bigint; bank_account bigint; gl bigint; product bigint; type_id bigint; cat bigint;
  color_id bigint; variant bigint; col text; sz record; pl record;
begin
  select u.id into admin from public.users u join public.user_roles ur on ur.user_id=u.id
    join public.roles r on r.id=ur.role_id
    where u.is_active and r.code='SUPER_ADMIN' order by u.id limit 1;
  if admin is null then raise exception 'Approved TEST fixture requires existing active administrator'; end if;
  perform set_config('request.jwt.claims',jsonb_build_object('sub',admin,'role','authenticated')::text,true);
  perform set_config('request.jwt.claim.sub',admin::text,true);

  select * into terminal from public.pos_terminals where is_active and default_bank_account_id is null
    and cashbox_id is not null and default_warehouse_id is not null order by id limit 1;
  if terminal.id is not null then
    select * into cur from public.currencies where is_base and is_active;
    -- Match the standard bank GL account for the configured native currency.
    select id into gl from public.gl_accounts where is_active and is_postable and account_type='ASSET'
      and code=case cur.code when 'USD' then '1112' when 'SYP' then '1111' end;
    if gl is null then raise exception 'No verified bank GL account for the base currency'; end if;
    insert into public.banks(name,code) values('TEST POS bank','TEST-POS-BANK') returning id into bank;
    insert into public.bank_accounts(bank_id,branch_id,currency_id,account_name)
      values(bank,terminal.branch_id,cur.id,'TEST POS bank account') returning id into bank_account;
    insert into public.financial_accounts(name,type,currency_id,branch_id,bank_account_id,gl_account_id)
      values('TEST POS bank financial account','BANK',cur.id,terminal.branch_id,bank_account,gl);
    -- Fill an empty configuration only; never replace an existing bank.
    update public.pos_terminals set default_bank_account_id=bank_account
      where id=terminal.id and default_bank_account_id is null;
  end if;

  if not exists(select 1 from public.products where slug='test-pos-final-matrix') then
    select pt.id into type_id from public.product_types pt where pt.is_active
      and not exists(select 1 from public.product_type_option_sets o where o.product_type_id=pt.id and o.is_required)
      and not exists(select 1 from public.product_type_attributes a where a.product_type_id=pt.id and a.is_required)
      order by pt.id limit 1;
    if type_id is null then raise exception 'No TEST product type without required options/attributes'; end if;
    insert into public.products(name,slug,product_type_id,status)
      values('TEST POS matrix','test-pos-final-matrix',type_id,'draft') returning id into product;
    insert into public.categories(name,slug) values('TEST POS category','test-pos-final-category') returning id into cat;
    insert into public.product_categories(product_id,category_id,is_primary) values(product,cat,true);
    insert into public.product_sizes(product_id,size_id)
      select product,id from public.sizes where is_active order by id limit 2;
    if (select count(*) from public.product_sizes where product_id=product)<2 then
      raise exception 'Two existing active sizes required';
    end if;
    foreach col in array array['TEST red','TEST blue'] loop
      insert into public.product_colors(product_id,name) values(product,col) returning id into color_id;
      for sz in select size_id from public.product_sizes where product_id=product order by size_id loop
        insert into public.product_variants(product_id,sku,variant_key,product_color_id,size_id)
          values(product,'TEST-POS-'||color_id||'-'||sz.size_id,'TEST',color_id,sz.size_id) returning id into variant;
        insert into public.barcodes(variant_id,barcode,barcode_type,is_primary,source)
          values(variant,'TEST-POS-'||variant,'CODE128',true,'internal');
        for pl in select l.id,l.currency_id from public.price_lists l where l.is_active and l.merged_into_id is null loop
          insert into public.variant_prices(variant_id,price_list_id,currency_id,amount)
            values(variant,pl.id,pl.currency_id,10);
        end loop;
      end loop;
    end loop;
    update public.products set status='published' where id=product;
  end if;
end $$;
-- Validate deferred catalog constraints before committing.
set constraints all immediate;
commit;
