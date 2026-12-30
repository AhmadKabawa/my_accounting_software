-- Apply atomically. Fails if portal roles/permissions already exist.
insert into public.roles(code,name,is_system_role,is_active)
values ('SALES_STAFF','موظف البيع',true,true);
insert into public.permissions(code,name,module) values
 ('sales_portal.access','تصفح بوابة البيع','sales_portal'),
 ('sales_portal.order','طلبات البيع','sales_portal'),
 ('sales_portal.other_branches','توفر الفروع الأخرى','sales_portal'),
 ('sales_portal.settings','إعدادات بوابة البيع','sales_portal');
insert into public.role_permissions(role_id,permission_id)
select r.id,p.id from public.roles r cross join public.permissions p where
 (r.code='SALES_STAFF' and p.code in ('sales_portal.access','sales_portal.order','parties.quick_add'))
 or (r.code='CASHIER' and p.code in ('sales_portal.access','sales_portal.order','sales_portal.other_branches'))
 or (r.code in ('MANAGER','SUPER_ADMIN') and p.code in
 ('sales_portal.access','sales_portal.order','sales_portal.other_branches','sales_portal.settings'));

create function erp.portal_guard(b bigint, perm text, writing boolean default false)
returns void language plpgsql stable set search_path='' as $$
begin
 perform erp.require_perm(array[perm]);
 if auth.uid() is null or erp.can_access_branch(b,writing) is not true then
  perform erp.raise_err('ERP16','PERMISSION_DENIED','Branch denied');
 end if;
end $$;

create function erp.portal_rule(reason text) returns void language plpgsql set search_path='' as $$
begin
 perform erp.raise_err('ERP22','INVALID_STATE','Portal request rejected','reason='||reason);
end $$;

create function erp.portal_policy(b bigint) returns jsonb language sql stable set search_path='' as $$
 with defaults(k,v) as (values ('stock_display','exact'),('low_stock_threshold','3'),
 ('other_branches','true'),('show_unavailable','true'),('customer_mode_price','true'),
 ('customer_mode_stock','level'),('order_expiry_hours','12')),
 effective as (
 select d.k,coalesce(s.value_text,d.v) val,s.updated_at from defaults d
 left join lateral (select value_text,updated_at from public.settings
 where setting_key='portal.'||d.k and (scope_type='GLOBAL' or (scope_type='BRANCH' and branch_id=b))
 order by (scope_type='BRANCH') desc limit 1) s on true)
 select jsonb_build_object('branch_id',b,'updated_at',max(updated_at),
 'can_edit',coalesce(erp.has_permission('sales_portal.settings') and erp.can_access_branch(b,true),false),
 'values',jsonb_object_agg(k,case
 when k in ('stock_display','customer_mode_stock') then to_jsonb(val)
 when k in ('low_stock_threshold','order_expiry_hours') then to_jsonb(val::integer)
 else to_jsonb(val::boolean) end)) from effective;
$$;

create function public.portal_settings_get(p_branch bigint) returns jsonb
language plpgsql stable security definer set search_path='' as $$
begin
 perform erp.portal_guard(p_branch,'sales_portal.access');
 return erp.portal_policy(p_branch);
end $$;

create function public.portal_settings_save(p_branch bigint,p_values jsonb,p_expected_updated_at timestamptz default null)
returns jsonb language plpgsql security definer set search_path='' as $$
declare k text; v jsonb; valid boolean; ver timestamptz;
begin
 perform erp.portal_guard(p_branch,'sales_portal.settings',true);
 if jsonb_typeof(p_values) is distinct from 'object' or p_values='{}' then
  perform erp.portal_rule('SETTINGS_INVALID_VALUE');
 end if;
 perform pg_advisory_xact_lock(hashtextextended('portal.policy.'||p_branch,0));
 ver:=(erp.portal_policy(p_branch)->>'updated_at')::timestamptz;
 if ver is distinct from p_expected_updated_at then perform erp.portal_rule('SETTINGS_CHANGED'); end if;
 for k,v in select * from jsonb_each(p_values) loop
  case
   when k='stock_display' then valid:=v in ('"hidden"','"level"','"exact"');
   when k='customer_mode_stock' then valid:=v in ('"hidden"','"level"');
   when k in ('other_branches','show_unavailable','customer_mode_price') then valid:=jsonb_typeof(v)='boolean';
   when k in ('low_stock_threshold','order_expiry_hours') then
    valid:=jsonb_typeof(v)='number' and v::text~'^[0-9]{1,4}$' and
      case when k='order_expiry_hours' then v between '1' and '168' else v between '0' and '1000' end;
   else perform erp.portal_rule('SETTINGS_UNKNOWN_KEY');
  end case;
  if valid is not true then perform erp.portal_rule('SETTINGS_INVALID_VALUE'); end if;
  insert into public.settings(scope_type,branch_id,setting_key,value_text,updated_by,updated_at)
  values ('BRANCH',p_branch,'portal.'||k,v#>>'{}',auth.uid(),clock_timestamp())
  on conflict (branch_id,setting_key) where scope_type='BRANCH' do update
   set value_text=excluded.value_text,updated_by=excluded.updated_by,updated_at=excluded.updated_at;
 end loop;
 return erp.portal_policy(p_branch);
end $$;

revoke all on function erp.portal_guard(bigint,text,boolean),erp.portal_policy(bigint),erp.portal_rule(text),
 public.portal_settings_get(bigint),public.portal_settings_save(bigint,jsonb,timestamptz) from public,anon,authenticated;
grant execute on function public.portal_settings_get(bigint),public.portal_settings_save(bigint,jsonb,timestamptz) to authenticated;
