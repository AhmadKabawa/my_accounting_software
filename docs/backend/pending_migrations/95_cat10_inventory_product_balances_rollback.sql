begin;
drop function if exists public.get_inventory_product_balances(jsonb);
notify pgrst, 'reload schema';
commit;
