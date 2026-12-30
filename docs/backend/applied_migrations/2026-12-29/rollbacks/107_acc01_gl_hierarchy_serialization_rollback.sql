drop trigger acc01_validate_gl_hierarchy on public.gl_accounts;
drop trigger acc01_serialize_gl_hierarchy on public.gl_accounts;
drop function erp.validate_gl_hierarchy_write();
drop function erp.assert_gl_hierarchy_acyclic();
drop function erp.lock_gl_hierarchy_write();
drop table erp.gl_hierarchy_write_lock;
notify pgrst,'reload schema';
