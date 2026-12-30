-- New internal helper; existing public.product_missing_required(bigint) remains unchanged.
do $guard$
begin
  if (select md5(replace(prosrc,E'\r\n',E'\n')) from pg_proc where oid='erp.product_publish_guard()'::regprocedure) is distinct from 'c49063df766f179c66be87163fc20309' then
    raise exception 'B61 baseline mismatch: product_publish_guard';
  end if;
  if to_regprocedure('erp.product_missing_required_for_type(bigint,bigint)') is not null then
    raise exception 'B61 helper already exists';
  end if;
end $guard$;
create function erp.product_missing_required_for_type(p_product bigint, p_product_type bigint)
returns table(kind text, item_id bigint, code text, name text)
language sql stable set search_path to ''
as $body$
  select 'attribute'::text, a.id, a.code::text, a.name::text
  from public.product_type_attributes t
  join public.attributes a on a.id=t.attribute_id and a.is_active
  where t.product_type_id=p_product_type and t.is_required
    and not exists(select 1 from public.product_attribute_values v where v.product_id=p_product and v.attribute_id=a.id)
  union all
  select 'option_set'::text, s.id, s.code::text, s.name::text
  from public.product_type_option_sets t
  join public.option_sets s on s.id=t.option_set_id and s.is_active
  where t.product_type_id=p_product_type and t.is_required
    and not exists(select 1 from public.product_option_values v where v.product_id=p_product and v.option_set_id=s.id);
$body$;
revoke all on function erp.product_missing_required_for_type(bigint,bigint) from public, anon, authenticated;
create or replace function erp.product_publish_guard()
returns trigger language plpgsql security definer set search_path to ''
as $function$
declare v_names text; v_type_changed boolean := false;
begin
  if tg_op='UPDATE' then
    v_type_changed := new.product_type_id is distinct from old.product_type_id;
    if v_type_changed then
      if exists(select 1 from public.product_variants v where v.product_id=new.id)
        or exists(select 1 from public.product_attribute_values v where v.product_id=new.id)
        or exists(select 1 from public.product_option_values v where v.product_id=new.id)
      then
        perform erp.raise_err('ERP28','REQUIRED_ATTRIBUTES_MISSING',
          'لا يمكن تغيير نوع المنتج بعد حفظ متغيراته أو قيم خصائصه أو خياراته','PRODUCT_TYPE_LOCKED');
      end if;
    end if;
  end if;
  if auth.uid() is not null and not erp.sys_active() then
    if tg_op = 'INSERT' and new.status::text <> 'draft' then
      perform erp.raise_err('ERP29','PRODUCT_MUST_START_DRAFT',
        'يُنشأ المنتج مسودة أولاً، ثم تُحفظ خصائصه، ثم يُنشر', format('status=%s', new.status));
    end if;
  end if;
  if tg_op='UPDATE' and new.status::text='published'
     and (v_type_changed or (auth.uid() is not null and not erp.sys_active() and old.status::text is distinct from 'published'))
  then
    select string_agg(m.name, '، ' order by m.kind,m.item_id) into v_names
    from erp.product_missing_required_for_type(new.id,new.product_type_id) m;
    if v_names is not null then
      perform erp.raise_err('ERP28','REQUIRED_ATTRIBUTES_MISSING',
        'لا يمكن نشر المنتج قبل تعبئة الخصائص الإلزامية: ' || v_names,'REQUIRED_ATTRIBUTES_MISSING');
    end if;
  end if;
  return new;
end
$function$;
notify pgrst, 'reload schema';
