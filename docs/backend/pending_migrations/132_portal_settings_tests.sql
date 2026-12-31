begin;
do $$
declare r record;
begin
 for r in select a.code,count(p.id) n from public.roles a
 left join public.role_permissions rp on rp.role_id=a.id
 left join public.permissions p on p.id=rp.permission_id and p.code like 'sales_portal.%' group by a.code loop
  if r.n<>(case r.code when 'SALES_STAFF' then 2 when 'CASHIER' then 3
   when 'SUPER_ADMIN' then 4 when 'MANAGER' then 4 else 0 end) then
   raise exception 'Unexpected permissions for %',r.code;
  end if;
 end loop;
 if exists(select from public.role_permissions rp join public.roles r1 on r1.id=rp.role_id
 join public.permissions p on p.id=rp.permission_id where r1.code='SALES_STAFF'
 and p.code not in ('sales_portal.access','sales_portal.order','parties.quick_add')) then
  raise exception 'Unexpected staff scope';
 end if;
 if has_function_privilege('anon','public.portal_settings_get(bigint)','execute') or
 has_function_privilege('authenticated','erp.portal_policy(bigint)','execute') then raise exception 'Unsafe grants'; end if;
end $$;
rollback;
