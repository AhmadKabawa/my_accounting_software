-- Read-only ACL/signature checks; not a substitute for role/paging/replay behavioral acceptance.
BEGIN READ ONLY;
DO $$
BEGIN
  ASSERT has_function_privilege('authenticated','public.get_product_cost_page_sorted(text,bigint,integer,integer,boolean,text)','EXECUTE');
  ASSERT NOT has_function_privilege('anon','public.get_product_cost_page_sorted(text,bigint,integer,integer,boolean,text)','EXECUTE');
  ASSERT has_function_privilege('authenticated','public.list_pricing_rules_sorted(text,bigint,text,integer,integer,text,boolean)','EXECUTE');
  ASSERT NOT has_function_privilege('anon','public.list_pricing_rules_sorted(text,bigint,text,integer,integer,text,boolean)','EXECUTE');
  ASSERT has_function_privilege('authenticated','public.get_cost_adjustment_batches_sorted(bigint,timestamptz,timestamptz,integer,text,boolean,bigint,timestamptz,bigint)','EXECUTE');
  ASSERT NOT has_function_privilege('anon','public.get_cost_adjustment_batches_sorted(bigint,timestamptz,timestamptz,integer,text,boolean,bigint,timestamptz,bigint)','EXECUTE');
END $$;
ROLLBACK;
