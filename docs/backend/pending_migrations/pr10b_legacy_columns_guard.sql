-- PR10b: reject writes through the retired price_rules REST columns.
create or replace function erp.guard_legacy_price_rule_columns()
returns trigger language plpgsql security invoker set search_path to ''
as $function$
begin
  if tg_op = 'INSERT' then
    if new.price_list_id is not null
       or new.calculation_method is not null
       or new.percentage is not null
       or new.cost_basis is not null
       or new.product_id is not null
       or new.category_id is not null
       or new.brand_id is not null
       or new.product_type_id is not null
       or new.target_currency_id is not null then
      perform erp.raise_err('ERP22','INVALID_STATE',
        'واجهة قواعد التسعير القديمة لم تعد مدعومة، استعمل save_pricing_rule');
    end if;
  elsif tg_op = 'UPDATE' then
    if new.price_list_id is distinct from old.price_list_id
       or new.calculation_method is distinct from old.calculation_method
       or new.percentage is distinct from old.percentage
       or new.cost_basis is distinct from old.cost_basis
       or new.product_id is distinct from old.product_id
       or new.category_id is distinct from old.category_id
       or new.brand_id is distinct from old.brand_id
       or new.product_type_id is distinct from old.product_type_id
       or new.target_currency_id is distinct from old.target_currency_id
       or new.is_active is distinct from (new.status = 'active') then
      perform erp.raise_err('ERP22','INVALID_STATE',
        'واجهة قواعد التسعير القديمة لم تعد مدعومة، استعمل save_pricing_rule');
    end if;
  end if;
  return new;
end
$function$;

drop trigger if exists trg_price_rules_legacy_columns_guard on public.price_rules;
create trigger trg_price_rules_legacy_columns_guard
before insert or update on public.price_rules
for each row execute function erp.guard_legacy_price_rule_columns();

revoke all on function erp.guard_legacy_price_rule_columns() from public, anon, authenticated;
notify pgrst, 'reload schema';
