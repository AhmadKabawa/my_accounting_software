-- Only immediately after P1, before assigning the role. Never remove branch settings.
do $$ begin
 if exists(select from public.user_roles u join public.roles r on r.id=u.role_id where r.code='SALES_STAFF') then
  raise exception 'SALES_STAFF assigned, abort rollback';
 end if;
end $$;
drop function public.portal_settings_save(bigint,jsonb,timestamptz), public.portal_settings_get(bigint);
drop function erp.portal_policy(bigint),erp.portal_guard(bigint,text,boolean),erp.portal_rule(text);
delete from public.role_permissions rp using public.permissions p,public.roles r
 where p.id=rp.permission_id and r.id=rp.role_id and
 ((p.code in ('sales_portal.access','sales_portal.order','sales_portal.other_branches','sales_portal.settings')
 and r.code in ('SALES_STAFF','MANAGER','SUPER_ADMIN','CASHIER'))
 or (p.code='parties.quick_add' and r.code='SALES_STAFF'));
delete from public.permissions where code in ('sales_portal.access','sales_portal.order','sales_portal.other_branches','sales_portal.settings');
delete from public.roles where code='SALES_STAFF';
