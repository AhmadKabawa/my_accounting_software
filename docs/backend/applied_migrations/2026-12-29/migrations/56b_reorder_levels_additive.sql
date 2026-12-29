CREATE VIEW public.v_reorder_levels WITH (security_invoker = true) AS
SELECT w.id AS warehouse_id, v.id AS variant_id, p.id AS product_id,
       p.name AS product_name, v.sku, v.variant_name,
       pc.name AS color_name, s.name AS size_name, v.size_id,
       ARRAY(SELECT DISTINCT cc.color_id FROM public.product_color_components cc
             WHERE cc.product_color_id = pc.id) AS color_ids,
       ARRAY(SELECT DISTINCT c.category_id FROM public.product_categories c
             WHERE c.product_id = p.id) AS category_ids,
       (SELECT string_agg(bc.barcode, ' ' ORDER BY bc.id)
        FROM public.barcodes bc WHERE bc.variant_id = v.id AND bc.is_active) AS barcode_search,
       COALESCE(b.quantity_on_hand, 0) AS quantity_on_hand,
       COALESCE(b.quantity_reserved, 0) AS quantity_reserved,
       COALESCE(b.quantity_on_hand, 0) - COALESCE(b.quantity_reserved, 0) AS quantity_available,
       COALESCE(i.incoming, 0) AS quantity_incoming,
       r.min_quantity, r.reorder_quantity,
       r.min_quantity IS NOT NULL AND
         COALESCE(b.quantity_on_hand, 0) - COALESCE(b.quantity_reserved, 0) <= r.min_quantity AS below_min,
       CASE WHEN r.min_quantity IS NULL THEN 0 ELSE GREATEST(r.min_quantity -
         COALESCE(b.quantity_on_hand, 0) + COALESCE(b.quantity_reserved, 0), 0) END AS shortage,
       v.is_active AND p.status = 'published' AS variant_active
FROM public.warehouses w
CROSS JOIN public.product_variants v
JOIN public.products p ON p.id = v.product_id
LEFT JOIN public.product_colors pc ON pc.id = v.product_color_id
LEFT JOIN public.sizes s ON s.id = v.size_id
LEFT JOIN public.inventory_balances b ON b.warehouse_id = w.id AND b.variant_id = v.id
LEFT JOIN public.variant_reorder_levels r ON r.warehouse_id = w.id AND r.variant_id = v.id
LEFT JOIN LATERAL (
  SELECT sum(t.quantity_in_transit) AS incoming
  FROM public.v_stock_in_transit t
  WHERE t.to_warehouse_id = w.id AND t.variant_id = v.id
) i ON true
WHERE w.is_active AND (current_user IN ('postgres','service_role') OR
  (erp.has_permission('inventory.view') AND erp.can_access_warehouse(w.id)));
REVOKE ALL ON public.v_reorder_levels FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.v_reorder_levels TO authenticated, service_role;
NOTIFY pgrst, 'reload schema';
