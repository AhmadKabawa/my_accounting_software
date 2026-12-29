-- Read-only structural checks; do not run the historical 56 replacement tests as acceptance of 56b.
BEGIN READ ONLY;
DO $$
BEGIN
  ASSERT (SELECT reloptions @> ARRAY['security_invoker=true'] FROM pg_class
    WHERE oid='public.v_reorder_levels'::regclass);
  ASSERT has_table_privilege('authenticated','public.v_reorder_levels','SELECT');
  ASSERT NOT has_table_privilege('anon','public.v_reorder_levels','SELECT');
  ASSERT NOT has_table_privilege('authenticated','public.v_reorder_levels','INSERT');
  ASSERT pg_get_viewdef('public.v_low_stock'::regclass) NOT LIKE '%v_reorder_levels%';
END $$;
ROLLBACK;
