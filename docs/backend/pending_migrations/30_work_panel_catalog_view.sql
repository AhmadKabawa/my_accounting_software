-- B7, test project only. Identity permission does not grant catalog writes.
begin;
insert into public.permissions(code, name, module, description)
values ('catalog.view', 'عرض هوية المنتج', 'catalog', 'Read product identity without catalog management')
on conflict (code) do nothing;
insert into public.role_permissions(role_id, permission_id)
select r.id, p.id from public.roles r cross join public.permissions p
where r.code in ('WAREHOUSE','PURCHASER','ACCOUNTANT','CASHIER','AUDITOR','MANAGER','SUPER_ADMIN')
  and r.is_active and p.code = 'catalog.view'
on conflict (role_id, permission_id) do nothing;
commit;
