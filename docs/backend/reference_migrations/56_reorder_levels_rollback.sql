BEGIN;
DROP VIEW public.v_reorder_levels;
CREATE OR REPLACE VIEW public.v_low_stock WITH (security_invoker = true) AS
SELECT warehouse_id, warehouse_code, warehouse_name, branch_id, is_sellable,
       variant_id, sku, variant_name, product_id, product_name,
       quantity_on_hand, quantity_reserved, quantity_available,
       quantity_incoming, min_quantity, reorder_quantity, below_min
FROM public.v_stock_available WHERE below_min;
NOTIFY pgrst, 'reload schema';
COMMIT;
