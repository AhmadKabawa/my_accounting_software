BEGIN;
DROP VIEW public.v_reorder_levels;
NOTIFY pgrst, 'reload schema';
COMMIT;
