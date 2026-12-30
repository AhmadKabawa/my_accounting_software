do $rollback_guard$ begin
  if exists(select 1 from erp.opening_readiness_signoffs)
     or exists(select 1 from public.settings where setting_key='REQUIRE_COST_ON_SALE' and value_text='Y') then
    raise exception 'Refusing rollback with persisted readiness signoffs or an enabled cost policy';
  end if;
end $rollback_guard$;
drop trigger b74_guard_opening_policy on public.settings;
drop function public.set_opening_cost_policy(bigint,boolean);
drop function public.approve_opening_readiness(bigint,text,boolean,boolean,boolean,text);
drop function public.opening_readiness(bigint);
CREATE OR REPLACE FUNCTION public.opening_readiness()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  perform erp.require_perm(array['accounting.manage','accounting.view']);
  return jsonb_build_object(
    'require_cost_on_sale', coalesce(erp.get_setting('REQUIRE_COST_ON_SALE'), 'N'),
    'variants_total', (select count(*) from public.product_variants),
    'variants_without_cost', (select count(*) from public.product_variants v
                               where not exists (select 1 from public.variant_costs c where c.variant_id = v.id)),
    'variants_with_stock_without_cost', (select count(distinct b.variant_id) from public.inventory_balances b
                                          where b.quantity_on_hand > 0
                                            and not exists (select 1 from public.variant_costs c where c.variant_id = b.variant_id)),
    'financial_accounts_without_opening', (select count(*) from public.financial_accounts f
                                            where f.is_active and not exists (
                                              select 1 from public.financial_transactions t
                                               where t.financial_account_id = f.id and t.transaction_type = 'OPENING')),
    'opening_stock_movements', (select count(*) from public.stock_movements m where m.movement_type = 'OPENING')
  );
end $function$;
drop function erp.guard_opening_policy_settings();
drop function erp.require_opening_ready(bigint);
drop function erp.lock_opening_readiness();
drop function erp.opening_readiness_snapshot(bigint);
drop table erp.opening_readiness_signoffs;
notify pgrst,'reload schema';
