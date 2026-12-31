-- mgtkjmkaydqrugvhplci test only. Simulated SQL claims of an active public user.
begin transaction read only;
set local statement_timeout='15s';
do $deny$
declare
  actor uuid; wh bigint; terminal bigint; list_id bigint; ccy bigint;
  item bigint; variant bigint; shade bigint;
begin
  select u.id into strict actor from public.users u where u.is_active and not exists(
    select from public.user_roles ur join public.roles r on r.id=ur.role_id
      left join public.role_permissions rp on rp.role_id=r.id left join public.permissions p on p.id=rp.permission_id
    where ur.user_id=u.id and r.is_active and (r.code='SUPER_ADMIN'
      or p.code in ('inventory.view','inventory.adjust','inventory.transfer','parties.manage','pricing.manage',
                    'catalog.manage','sales.create','pos.session','audit.view')))
    order by u.id limit 1;
  select id into strict wh from public.warehouses where is_active order by id limit 1;
  select id into strict terminal from public.pos_terminals where is_active order by id limit 1;
  select id,currency_id into strict list_id,ccy from public.price_lists where is_active order by id limit 1;
  select product_id,id into strict item,variant from public.product_variants order by id limit 1;
  select id into strict shade from public.product_colors order by id limit 1;
  perform set_config('request.jwt.claim.sub',actor::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'role','authenticated')::text,true);
  set local role authenticated;
  begin
    perform 1 from public.search_inventory_picker_variants(wh);
    raise exception 'Unprivileged inventory picker';
  exception when sqlstate 'ERP16' then null;
  end;
  begin
    perform public.suggest_party_role_code('CUSTOMER');
    raise exception 'Unprivileged suggestion';
  exception when sqlstate 'ERP16' then null;
  end;
  begin
    perform 1 from public.preview_manual_variant_price(array[variant],list_id,1);
    raise exception 'Unprivileged preview';
  exception when sqlstate 'ERP16' then null;
  end;
  begin
    perform 1 from public.list_variant_price_history(item);
    raise exception 'Unprivileged history';
  exception when sqlstate 'ERP16' then null;
  end;
  begin
    perform 1 from public.pos_catalog_products(terminal,list_id,ccy);
    raise exception 'Unprivileged ordinary catalog';
  exception when sqlstate 'ERP16' then null;
  end;
  begin
    perform 1 from public.pos_catalog_favorite_products(terminal,list_id,ccy,array[item]);
    raise exception 'Unprivileged filtered catalog';
  exception when sqlstate 'ERP16' then null;
  end;
  begin
    perform public.attach_product_image(item,'nonexistent');
    raise exception 'Unprivileged product attachment';
  exception when sqlstate 'ERP16' then null;
  end;
  begin
    perform public.attach_color_image(shade,'nonexistent');
    raise exception 'Unprivileged color attachment';
  exception when sqlstate 'ERP16' then null;
  end;
  begin
    perform public.save_product_definition_full(item,now(),'{}');
    raise exception 'Unprivileged product save';
  exception when sqlstate 'ERP16' then null;
  end;
  reset role;
end $deny$;
select 'NINE_CATALOG_ERP16_DENIALS_PASS' as outcome;
rollback;
