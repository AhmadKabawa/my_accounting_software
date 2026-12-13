-- PR10a_multi_target_tests
-- Rollback-only integration suite. Run as a privileged test session; no fixture survives.
begin;
select set_config('request.jwt.claim.sub','e509914b-a309-4da1-8dab-210860c32e35',true);

do $multi_target$
declare
  v_brand bigint; v_category bigint; v_tag bigint;
  v_types bigint[] := '{}'; v_products bigint[] := '{}'; v_variants bigint[] := '{}';
  v_type bigint; v_product bigint; v_variant bigint; v_rule jsonb; v_rule_id bigint;
  v_scope text; v_expected text; v_i integer; v_list bigint;
  v_winner bigint; v_source text; v_err boolean;
begin
  insert into public.brands(name,slug) values('PR10 test brand','pr10-test-brand') returning id into v_brand;
  insert into public.categories(name,slug) values('PR10 test category','pr10-test-category') returning id into v_category;
  insert into public.tags(name,slug) values('PR10 test tag','pr10-test-tag') returning id into v_tag;

  for v_i in 1..10 loop
    insert into public.product_types(name,code)
      values('PR10 type '||v_i,'PR10-TYPE-'||v_i) returning id into v_type;
    v_types := array_append(v_types,v_type);
    insert into public.products(name,slug,product_type_id,brand_id,status)
      values('PR10 product '||v_i,'pr10-product-'||v_i,v_type,
             case when v_i in (1,4) then v_brand else null end,'draft')
      returning id into v_product;
    v_products := array_append(v_products,v_product);
    if v_i in (1,2) then
      insert into public.product_categories(product_id,category_id,is_primary)
        values(v_product,v_category,false);
    end if;
    if v_i in (1,3) then
      insert into public.product_tags(product_id,tag_id) values(v_product,v_tag);
    end if;
    insert into public.product_variants(product_id,sku,variant_key,is_default,is_active)
      values(v_product,'PR10-SKU-'||v_i,'PR10-VKEY-'||v_i,true,true)
      returning id into v_variant;
    v_variants := array_append(v_variants,v_variant);
    insert into public.variant_costs(variant_id,currency_id,average_cost,last_purchase_cost)
      values(v_variant,1,100,100);
  end loop;

  v_rule := public.save_pricing_rule(jsonb_build_object(
    'code','PR10-TEN-PRODUCTS','name','PR10 ten product coverage',
    'status','active','priority',-100,
    'lines',jsonb_build_array(
      jsonb_build_object('price_list_id',2,'calculation_method','markup','percentage',10,'cost_basis','last_purchase','is_active',true),
      jsonb_build_object('price_list_id',4,'calculation_method','markup','percentage',12,'cost_basis','last_purchase','is_active',true)),
    'targets',jsonb_build_array(
      jsonb_build_object('target_type','product','target_id',v_products[1]),
      jsonb_build_object('target_type','category','target_id',v_category),
      jsonb_build_object('target_type','tag','target_id',v_tag),
      jsonb_build_object('target_type','brand','target_id',v_brand),
      jsonb_build_object('target_type','product_type','target_id',v_types[5]))));
  v_rule_id := (v_rule->'rule'->>'id')::bigint;

  for v_i in 1..5 loop
    select scope_type into v_scope
      from public.get_product_applicable_rules(v_products[v_i],2)
     where rule_id=v_rule_id;
    v_expected := case v_i when 1 then 'product' when 2 then 'category'
                           when 3 then 'tag' when 4 then 'brand' else 'product_type' end;
    if v_scope is distinct from v_expected then
      raise exception 'target type match failed for fixture %: expected %, got %',v_i,v_expected,v_scope;
    end if;
  end loop;
  for v_i in 6..10 loop
    if exists(select 1 from public.get_product_applicable_rules(v_products[v_i],2) where rule_id=v_rule_id) then
      raise exception 'unrelated product % matched the five-target rule',v_i;
    end if;
  end loop;

  -- 10 products × 2 price lists: diagnostic winner and sale resolver must agree.
  for v_i in 1..10 loop
    for v_list in select unnest(array[2,4]::bigint[]) loop
      select rule_id into v_winner
        from erp.price_rule_candidates(v_products[v_i],v_list,now()) where is_winning;
      select source into v_source from public.resolve_price(v_variants[v_i],v_list,null,now());
      if v_winner is null then
        if v_source is not null then
          raise exception 'product %, list % has source % but no candidate winner',v_i,v_list,v_source;
        end if;
      elsif v_source is distinct from ('RULE:'||v_winner||':markup') then
        raise exception 'product %, list % winner/source mismatch: %, %',v_i,v_list,v_winner,v_source;
      end if;
    end loop;
  end loop;

  -- The first fixture has several matches in one rule; strongest specificity is product.
  select scope_type into v_scope
    from public.get_product_applicable_rules(v_products[1],2) where rule_id=v_rule_id;
  if v_scope <> 'product' then raise exception 'multiple-target specificity did not select product'; end if;

  -- All five polymorphic target kinds are protected from deletion (FK SQLSTATE 23503).
  v_err:=false; begin delete from public.products where id=v_products[1];
    exception when sqlstate '23503' then v_err:=true; end;
  if not v_err then raise exception 'product target delete was not blocked'; end if;
  v_err:=false; begin delete from public.categories where id=v_category;
    exception when sqlstate '23503' then v_err:=true; end;
  if not v_err then raise exception 'category target delete was not blocked'; end if;
  v_err:=false; begin delete from public.brands where id=v_brand;
    exception when sqlstate '23503' then v_err:=true; end;
  if not v_err then raise exception 'brand target delete was not blocked'; end if;
  v_err:=false; begin delete from public.product_types where id=v_types[5];
    exception when sqlstate '23503' then v_err:=true; end;
  if not v_err then raise exception 'product_type target delete was not blocked'; end if;
  v_err:=false; begin delete from public.tags where id=v_tag;
    exception when sqlstate '23503' then v_err:=true; end;
  if not v_err then raise exception 'tag target delete was not blocked'; end if;
end
$multi_target$;

do $crud_and_filters$
declare
  v_category bigint; v_tag bigint; v_inactive_tag bigint;
  v_rule jsonb; v_id bigint; v_id2 bigint; v_count integer;
  v_summary jsonb; v_lists bigint[]; v_total bigint; v_err boolean;
begin
  insert into public.categories(name,slug) values('PR10 CRUD category','pr10-crud-category') returning id into v_category;
  insert into public.tags(name,slug) values('PR10 CRUD tag','pr10-crud-tag') returning id into v_tag;
  insert into public.tags(name,slug,is_active) values('PR10 inactive tag','pr10-inactive-tag',false) returning id into v_inactive_tag;
  insert into public.product_categories(product_id,category_id,is_primary) values(11,v_category,false);
  insert into public.product_tags(product_id,tag_id) values(11,v_tag);

  v_rule:=public.save_pricing_rule(jsonb_build_object(
    'code','PR10-MULTI-CRUD','name','PR10 multi CRUD','status','active','priority',-100,
    'lines',jsonb_build_array(
      jsonb_build_object('price_list_id',2,'calculation_method','markup','percentage',10,'cost_basis','last_purchase','is_active',true),
      jsonb_build_object('price_list_id',4,'calculation_method','markup','percentage',12,'cost_basis','last_purchase','is_active',true)),
    'targets',jsonb_build_array(
      jsonb_build_object('target_type','product','target_id',11),
      jsonb_build_object('target_type','category','target_id',v_category),
      jsonb_build_object('target_type','tag','target_id',v_tag),
      jsonb_build_object('target_type','brand','target_id',2),
      jsonb_build_object('target_type','product_type','target_id',8))));
  v_id:=(v_rule->'rule'->>'id')::bigint;

  -- Omitted arrays preserve; empty arrays replace with empty.
  perform public.save_pricing_rule(jsonb_build_object('id',v_id,'name','PR10 CRUD updated'));
  if (select count(*) from public.price_rule_targets where rule_id=v_id)<>5 then raise exception 'omitted targets were not preserved'; end if;
  if (select count(*) from public.price_rule_lines where rule_id=v_id)<>2 then raise exception 'omitted lines were not preserved'; end if;

  v_rule:=public.save_pricing_rule(jsonb_build_object(
    'code','PR10-DUP','name','PR10 duplicate','status','draft',
    'targets',jsonb_build_array(
      jsonb_build_object('target_type','product','target_id',11),
      jsonb_build_object('target_type','product','target_id',11)),
    'lines',jsonb_build_array(
      jsonb_build_object('price_list_id',2,'calculation_method','markup','percentage',1,'cost_basis','last_purchase','is_active',true))));
  v_id2:=(v_rule->'rule'->>'id')::bigint;
  if (select count(*) from public.price_rule_targets where rule_id=v_id2)<>1 then raise exception 'duplicate targets were not merged'; end if;
  perform public.save_pricing_rule(jsonb_build_object('id',v_id2,'targets','[]'::jsonb,'lines','[]'::jsonb));
  if exists(select 1 from public.price_rule_targets where rule_id=v_id2)
     or exists(select 1 from public.price_rule_lines where rule_id=v_id2) then
    raise exception 'empty arrays did not clear groups';
  end if;

  v_err:=false;
  begin perform public.save_pricing_rule(jsonb_build_object('code','PR10-INACTIVE','name','PR10 inactive','status','draft',
    'targets',jsonb_build_array(jsonb_build_object('target_type','tag','target_id',v_inactive_tag))));
  exception when sqlstate 'ERP22' then v_err:=true; end;
  if not v_err then raise exception 'inactive target did not fail ERP22'; end if;
  v_err:=false;
  begin perform public.save_pricing_rule(jsonb_build_object('code','PR10-MISSING','name','PR10 missing target','status','draft',
    'targets',jsonb_build_array(jsonb_build_object('target_type','tag','target_id',9223372036854770000))));
  exception when sqlstate 'ERP22' then v_err:=true; end;
  if not v_err then raise exception 'nonexistent target did not fail ERP22'; end if;

  v_rule:=public.save_pricing_rule(jsonb_build_object(
    'code','PR10-ADD-REMOVE','name','PR10 add/remove','status','active',
    'lines',jsonb_build_array(jsonb_build_object('price_list_id',2,'calculation_method','markup','percentage',2,'cost_basis','last_purchase','is_active',true)),
    'targets',jsonb_build_array(jsonb_build_object('target_type','product','target_id',11))));
  v_id2:=(v_rule->'rule'->>'id')::bigint;
  if (public.add_rule_target(v_id2,'product',11)->>'already_existed')::boolean is not true then
    raise exception 'duplicate add_rule_target was not idempotent';
  end if;
  perform public.add_rule_target(v_id2,'category',v_category);
  perform public.remove_rule_target(v_id2,'category',v_category);
  v_err:=false; begin perform public.remove_rule_target(v_id2,'product',11);
    exception when sqlstate 'ERP22' then v_err:=true; end;
  if not v_err then raise exception 'removing last active target was not rejected'; end if;
  v_err:=false; begin perform public.add_rule_target(9,'product',11);
    exception when sqlstate 'ERP22' then v_err:=true; end;
  if not v_err then raise exception 'system rule accepted a target'; end if;

  v_rule:=public.save_pricing_rule(jsonb_build_object(
    'code','PR10-TARGETLESS','name','PR10 targetless','status','draft',
    'lines',jsonb_build_array(jsonb_build_object('price_list_id',2,'calculation_method','markup','percentage',1,'cost_basis','last_purchase','is_active',true))));
  v_id2:=(v_rule->'rule'->>'id')::bigint;
  v_err:=false; begin perform public.set_pricing_rule_status(v_id2,'active');
    exception when sqlstate 'ERP22' then v_err:=true; end;
  if not v_err then raise exception 'targetless activation was not rejected'; end if;

  select targets_count,targets_summary,price_list_ids,total_count
    into v_count,v_summary,v_lists,v_total
    from public.list_pricing_rules('active',2,'PR10',100,0) where rule_id=v_id;
  if v_count<>5 or v_summary->>'product'<>'1' or v_summary->>'category'<>'1'
     or v_summary->>'tag'<>'1' or v_summary->>'brand'<>'1'
     or v_summary->>'product_type'<>'1' then
    raise exception 'list target summary/count mismatch: %, %',v_count,v_summary;
  end if;
  if v_lists<>array[2,4]::bigint[] then raise exception 'price_list_ids mismatch: %',v_lists; end if;
  if v_total<2 then raise exception 'total_count mismatch: %',v_total; end if;
  if exists(select 1 from public.list_pricing_rules('draft',4,'PR10',100,0) where rule_id=v_id) then
    raise exception 'status/list filter returned wrong row';
  end if;
  if not exists(select 1 from public.list_pricing_rules(null,4,'CRUD updated',100,0) where rule_id=v_id) then
    raise exception 'search filter did not return row';
  end if;
  if exists(select 1 from public.list_pricing_rules(null,4,'PR10',1,1000)) then
    raise exception 'pagination offset was ignored';
  end if;
end
$crud_and_filters$;

do $priority_validity_and_legacy_guard$
declare
  v_rule jsonb; v_global bigint; v_global2 bigint; v_specific bigint; v_winner bigint;
  v_now timestamptz:=now(); v_future timestamptz:=now()+interval '1 day';
  v_expired timestamptz:=now()-interval '1 day'; v_err boolean; v_row record; v_count integer:=0;
begin
  -- Isolate product 11 from all earlier PR10 fixtures before asserting ranking.
  -- Earlier blocks intentionally leave active CRUD/target fixtures on product 11.
  update public.price_rules set status='disabled',is_active=false
   where code like 'PR10-%' or id=3;

  -- A targetless forced global row is synthetic: public save/status APIs deliberately reject
  -- activating non-system targetless rules. It exists only inside this rollback test to exercise
  -- the resolver's forced-global precedence branch.
  insert into public.price_rules(code,name,status,priority,is_forced,is_active)
    values('PR10-FORCED-GLOBAL-A','PR10 forced global A','active',1,true,true) returning id into v_global;
  insert into public.price_rule_lines(rule_id,price_list_id,calculation_method,percentage,cost_basis,is_active)
    values(v_global,2,'markup',5,'last_purchase',true);
  v_rule:=public.save_pricing_rule(jsonb_build_object(
    'code','PR10-FORCED-SPECIFIC','name','PR10 forced specific','status','active','priority',2,'is_forced',true,
    'lines',jsonb_build_array(jsonb_build_object('price_list_id',2,'calculation_method','markup','percentage',6,'cost_basis','last_purchase','is_active',true)),
    'targets',jsonb_build_array(jsonb_build_object('target_type','product','target_id',11))));
  v_specific:=(v_rule->'rule'->>'id')::bigint;
  select rule_id into v_winner from erp.price_rule_candidates(11,2,v_now) where is_winning;
  if v_winner<>v_global then raise exception 'forced priority did not beat forced specificity'; end if;

  insert into public.price_rules(code,name,status,priority,is_forced,is_active)
    values('PR10-FORCED-GLOBAL-B','PR10 forced global B','active',1,true,true) returning id into v_global2;
  insert into public.price_rule_lines(rule_id,price_list_id,calculation_method,percentage,cost_basis,is_active)
    values(v_global2,2,'markup',7,'last_purchase',true);
  select rule_id into v_winner from erp.price_rule_candidates(11,2,v_now) where is_winning;
  if v_winner<>least(v_global,v_global2) then raise exception 'forced priority tie did not use smallest id'; end if;

  insert into public.price_rules(code,name,status,priority,is_forced,is_active)
    values('PR10-FORCED-GLOBAL-OVER-ORD','PR10 forced global over ordinary','active',100,true,true) returning id into v_global2;
  insert into public.price_rule_lines(rule_id,price_list_id,calculation_method,percentage,cost_basis,is_active)
    values(v_global2,2,'markup',8,'last_purchase',true);
  update public.price_rules set status='disabled',is_active=false where id in (v_global,v_specific);
  update public.price_rules set status='disabled',is_active=false where id=(select id from public.price_rules where code='PR10-FORCED-GLOBAL-B');
  v_rule:=public.save_pricing_rule(jsonb_build_object(
    'code','PR10-ORDINARY-SPECIFIC','name','PR10 ordinary specific','status','active','priority',-100,
    'lines',jsonb_build_array(jsonb_build_object('price_list_id',2,'calculation_method','markup','percentage',9,'cost_basis','last_purchase','is_active',true)),
    'targets',jsonb_build_array(jsonb_build_object('target_type','product','target_id',11))));
  v_specific:=(v_rule->'rule'->>'id')::bigint;
  select rule_id into v_winner from erp.price_rule_candidates(11,2,v_now) where is_winning;
  if v_winner<>v_global2 then raise exception 'forced global did not beat ordinary specific'; end if;
  update public.price_rules set status='disabled',is_active=false where id in (v_global2,v_specific);

  -- Ordinary specificity beats a globally better numeric priority.
  insert into public.price_rules(code,name,status,priority,is_active)
    values('PR10-ORDINARY-GLOBAL','PR10 ordinary global','active',-100,true) returning id into v_global;
  insert into public.price_rule_lines(rule_id,price_list_id,calculation_method,percentage,cost_basis,is_active)
    values(v_global,2,'markup',1,'last_purchase',true);
  v_rule:=public.save_pricing_rule(jsonb_build_object(
    'code','PR10-ORDINARY-PRODUCT','name','PR10 ordinary product','status','active','priority',100,
    'lines',jsonb_build_array(jsonb_build_object('price_list_id',2,'calculation_method','markup','percentage',2,'cost_basis','last_purchase','is_active',true)),
    'targets',jsonb_build_array(jsonb_build_object('target_type','product','target_id',11))));
  v_specific:=(v_rule->'rule'->>'id')::bigint;
  select rule_id into v_winner from erp.price_rule_candidates(11,2,v_now) where is_winning;
  if v_winner<>v_specific then raise exception 'ordinary specificity did not beat priority'; end if;
  update public.price_rules set status='disabled',is_active=false where id in (v_global,v_specific);

  v_rule:=public.save_pricing_rule(jsonb_build_object(
    'code','PR10-FUTURE','name','PR10 future','status','active','priority',-500,'valid_from',v_future,
    'lines',jsonb_build_array(jsonb_build_object('price_list_id',2,'calculation_method','markup','percentage',3,'cost_basis','last_purchase','is_active',true)),
    'targets',jsonb_build_array(jsonb_build_object('target_type','product','target_id',11))));
  v_specific:=(v_rule->'rule'->>'id')::bigint;
  if exists(select 1 from erp.price_rule_candidates(11,2,v_now) where rule_id=v_specific)
     or not exists(select 1 from erp.price_rule_candidates(11,2,v_future) where rule_id=v_specific) then
    raise exception 'valid_from boundary failed';
  end if;
  update public.price_rules set status='disabled',is_active=false where id=v_specific;
  v_rule:=public.save_pricing_rule(jsonb_build_object(
    'code','PR10-EXPIRED','name','PR10 expired','status','active','priority',-500,'valid_to',v_expired,
    'lines',jsonb_build_array(jsonb_build_object('price_list_id',2,'calculation_method','markup','percentage',3,'cost_basis','last_purchase','is_active',true)),
    'targets',jsonb_build_array(jsonb_build_object('target_type','product','target_id',11))));
  v_specific:=(v_rule->'rule'->>'id')::bigint;
  if exists(select 1 from erp.price_rule_candidates(11,2,v_now) where rule_id=v_specific) then
    raise exception 'valid_to expiry boundary failed';
  end if;

  -- Guard must allow all three deployed rules to be saved through the supported RPC.
  for v_row in select id,code,name,status,priority,is_forced,valid_from,valid_to,notes
                 from public.price_rules where id in (3,4,9) order by id
  loop
    perform public.save_pricing_rule(jsonb_build_object(
      'id',v_row.id,'code',v_row.code,'name',v_row.name,'status',v_row.status,
      'priority',v_row.priority,'is_forced',v_row.is_forced,
      'valid_from',v_row.valid_from,'valid_to',v_row.valid_to,'notes',v_row.notes));
    v_count:=v_count+1;
  end loop;
  if v_count<>3 then raise exception 'expected three live rule updates, got %',v_count; end if;

  v_err:=false; begin update public.price_rules set percentage=percentage+1 where id=3;
    exception when sqlstate 'ERP22' then v_err:=true; end;
  if not v_err then raise exception 'legacy column update was not blocked'; end if;
  -- id 3 is deliberately disabled above for resolver isolation; use active rule 4
  -- so this UPDATE actually attempts to create a status/is_active mismatch.
  v_err:=false; begin update public.price_rules set is_active=false where id=4;
    exception when sqlstate 'ERP22' then v_err:=true; end;
  if not v_err then raise exception 'status/is_active mismatch was not blocked'; end if;
  v_err:=false; begin insert into public.price_rules(code,name,calculation_method,percentage)
    values('PR10-LEGACY-INSERT','PR10 legacy insert','markup',1);
    exception when sqlstate 'ERP22' then v_err:=true; end;
  if not v_err then raise exception 'legacy insert was not blocked'; end if;
end
$priority_validity_and_legacy_guard$;


do $target_precedence$
declare
  v_category bigint; v_tag bigint; v_rule jsonb; v_category_rule bigint;
  v_winner bigint;
begin
  -- Isolate this ranking section from all active fixtures created by earlier blocks.
  update public.price_rules set status='disabled',is_active=false
   where code like 'PR10-%' or id=3;
  insert into public.categories(name,slug) values('PR10 precedence category','pr10-precedence-category') returning id into v_category;
  insert into public.tags(name,slug) values('PR10 precedence tag','pr10-precedence-tag') returning id into v_tag;
  insert into public.product_categories(product_id,category_id,is_primary) values(11,v_category,false);
  insert into public.product_tags(product_id,tag_id) values(11,v_tag);

  v_rule:=public.save_pricing_rule(jsonb_build_object('code','PR10-CATEGORY-WINS','name','PR10 category wins','status','active','priority',100,
    'lines',jsonb_build_array(jsonb_build_object('price_list_id',2,'calculation_method','markup','percentage',1,'cost_basis','last_purchase','is_active',true)),
    'targets',jsonb_build_array(jsonb_build_object('target_type','category','target_id',v_category))));
  v_category_rule:=(v_rule->'rule'->>'id')::bigint;
  perform public.save_pricing_rule(jsonb_build_object('code','PR10-TAG-LOSES-CATEGORY','name','PR10 tag loses category','status','active','priority',-100,
    'lines',jsonb_build_array(jsonb_build_object('price_list_id',2,'calculation_method','markup','percentage',2,'cost_basis','last_purchase','is_active',true)),
    'targets',jsonb_build_array(jsonb_build_object('target_type','tag','target_id',v_tag))));
  select rule_id into v_winner from erp.price_rule_candidates(11,2,now()) where is_winning;
  if v_winner<>v_category_rule then raise exception 'category must rank ahead of tag'; end if;
  update public.price_rules set status='disabled',is_active=false where code in ('PR10-CATEGORY-WINS','PR10-TAG-LOSES-CATEGORY');

  v_rule:=public.save_pricing_rule(jsonb_build_object('code','PR10-BRAND-LOWER','name','PR10 brand lower','status','active','priority',100,
    'lines',jsonb_build_array(jsonb_build_object('price_list_id',2,'calculation_method','markup','percentage',1,'cost_basis','last_purchase','is_active',true)),
    'targets',jsonb_build_array(jsonb_build_object('target_type','brand','target_id',2))));
  perform public.save_pricing_rule(jsonb_build_object('code','PR10-TAG-AHEAD-BRAND','name','PR10 tag ahead brand','status','active','priority',-100,
    'lines',jsonb_build_array(jsonb_build_object('price_list_id',2,'calculation_method','markup','percentage',2,'cost_basis','last_purchase','is_active',true)),
    'targets',jsonb_build_array(jsonb_build_object('target_type','tag','target_id',v_tag))));
  select rule_id into v_winner from erp.price_rule_candidates(11,2,now()) where is_winning;
  if v_winner<>(select id from public.price_rules where code='PR10-TAG-AHEAD-BRAND') then
    raise exception 'tag must rank ahead of brand';
  end if;
end
$target_precedence$;

rollback;
