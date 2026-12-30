-- Test project only. Guard against later edits before restoring.
do $guard$ begin
if (select md5(replace(prosrc,E'\r\n',E'\n')) from pg_proc where oid='erp.product_publish_guard()'::regprocedure) is distinct from 'dd3e6ec80c7c32a6c361eb75a1028128'
or (select md5(replace(prosrc,E'\r\n',E'\n')) from pg_proc where oid='erp.product_missing_required_for_type(bigint,bigint)'::regprocedure) is distinct from '28e2245ed63a6acc804268e34cfba5f8'
then raise exception 'B61 rollback baseline mismatch'; end if;
end $guard$;
-- Baseline prosrc md5 (CRLF normalized) before migration: c49063df766f179c66be87163fc20309
-- Restore exact presnapshot function; run only on test project.
CREATE OR REPLACE FUNCTION erp.product_publish_guard()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_names text;
begin
  if auth.uid() is not null and not erp.sys_active() then
    if tg_op = 'INSERT' and new.status::text <> 'draft' then
      perform erp.raise_err('ERP29','PRODUCT_MUST_START_DRAFT',
        'يُنشأ المنتج مسودة أولاً، ثم تُحفظ خصائصه، ثم يُنشر', format('status=%s', new.status));
    end if;
    if tg_op = 'UPDATE' and new.status::text = 'published'
       and (old.status::text is distinct from 'published' or new.product_type_id is distinct from old.product_type_id) then
      select string_agg(m.name, '، ') into v_names from public.product_missing_required(new.id) m;
      if v_names is not null then
        perform erp.raise_err('ERP28','REQUIRED_ATTRIBUTES_MISSING',
          'لا يمكن نشر المنتج قبل تعبئة الخصائص الإلزامية: ' || v_names);
      end if;
    end if;
  end if;
  return new;
end $function$;
-- The new helper is no longer referenced by the restored guard.
drop function erp.product_missing_required_for_type(bigint,bigint);
notify pgrst, 'reload schema';
