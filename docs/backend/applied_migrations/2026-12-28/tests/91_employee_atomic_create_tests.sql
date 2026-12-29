-- Read-only ACL/signature checks; not a substitute for role/paging/replay behavioral acceptance.
BEGIN READ ONLY;
DO $$
BEGIN
  ASSERT has_function_privilege('authenticated','public.create_employee_atomic(uuid,bigint,bigint,text,text,text,text,date,boolean)','EXECUTE');
  ASSERT NOT has_function_privilege('anon','public.create_employee_atomic(uuid,bigint,bigint,text,text,text,text,date,boolean)','EXECUTE');
END $$;
ROLLBACK;
