do $rollback$ begin
  if exists(select 1 from public.fiscal_periods where reopened_at is not null or reopened_by is not null) then
    raise exception 'Preserve committed fiscal reopening audit before rollback';
  end if;
end $rollback$;
drop function public.set_fiscal_period_status(bigint,text,text);
drop trigger acc03_guard_fiscal_insert on public.fiscal_periods;
CREATE OR REPLACE FUNCTION erp.fiscal_period_guard()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if tg_op = 'DELETE' then
    if old.status = 'LOCKED' then
      perform erp.raise_err('ERP13','PERIOD_LOCKED','الفترة مقفلة نهائياً ولا تُحذف');
    end if;
    return old;
  end if;
  if old.status = 'LOCKED' then
    perform erp.raise_err('ERP13','PERIOD_LOCKED','الفترة مقفلة نهائياً ولا تُعدَّل');
  end if;
  if new.status is distinct from old.status then
    if auth.uid() is not null and not erp.has_any_permission(array['accounting.post']) then
      perform erp.raise_err('ERP16','PERMISSION_DENIED','لا تملك صلاحية إغلاق الفترات','accounting.post');
    end if;
    if new.status in ('CLOSED','LOCKED') then
      new.closed_at := coalesce(new.closed_at, now());
      new.closed_by := coalesce(new.closed_by, auth.uid());
    else
      new.closed_at := null; new.closed_by := null;
    end if;
  end if;
  return new;
end $function$;
CREATE OR REPLACE FUNCTION erp.journal_guard()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  p public.fiscal_periods; v_cnt int; v_d numeric; v_c numeric; v_bad int; v_orig text;
begin
  select * into p from public.fiscal_periods where id = new.fiscal_period_id;
  if new.entry_date < p.start_date or new.entry_date > p.end_date then
    perform erp.raise_err('ERP08','PERIOD_CLOSED','تاريخ القيد خارج الفترة المحاسبية المحددة');
  end if;
  if tg_op = 'INSERT' then
    if new.status <> 'DRAFT' then
      perform erp.raise_err('ERP02','DOC_BAD_TRANSITION','يُنشأ القيد مسودة ثم يُرحَّل بعد إضافة أسطره');
    end if;
    return new;
  end if;
  if new.status = 'POSTED' and old.status = 'DRAFT' then
    if p.status = 'LOCKED' then
      perform erp.raise_err('ERP13','PERIOD_LOCKED','الفترة المحاسبية مقفلة نهائياً');
    elsif p.status <> 'OPEN' then
      perform erp.raise_err('ERP08','PERIOD_CLOSED','لا ترحيل في فترة مغلقة');
    end if;
    select count(*), coalesce(sum(debit_base), 0), coalesce(sum(credit_base), 0)
      into v_cnt, v_d, v_c from public.journal_entry_lines where journal_entry_id = new.id;
    if v_cnt < 2 then
      perform erp.raise_err('ERP21','JOURNAL_TOO_FEW_LINES','القيد يحتاج سطرين على الأقل');
    end if;
    if v_d <> v_c or v_d = 0 then
      perform erp.raise_err('ERP07','JOURNAL_UNBALANCED','القيد غير متوازن', format('debit_base=%s;credit_base=%s', v_d, v_c));
    end if;
    select count(*) into v_bad
      from public.journal_entry_lines l join public.gl_accounts a on a.id = l.gl_account_id
     where l.journal_entry_id = new.id and (not a.is_postable or not a.is_active);
    if v_bad > 0 then
      perform erp.raise_err('ERP09','GL_ACCOUNT_NOT_POSTABLE','القيد يحوي حساباً غير قابل للترحيل أو غير فعّال');
    end if;
    if new.reversal_of_id is not null then
      select j.status into v_orig from public.journal_entries j where j.id = new.reversal_of_id;
      if v_orig is distinct from 'POSTED' then
        perform erp.raise_err('ERP02','DOC_BAD_TRANSITION','لا يُعكس إلا قيد مُرحَّل');
      end if;
    end if;
    new.posted_at := coalesce(new.posted_at, now());
    new.posted_by := coalesce(new.posted_by, auth.uid());
  end if;
  return new;
end $function$;
drop function erp.require_global_fiscal_transition();
alter table public.fiscal_periods drop column reopened_by,drop column reopened_at;
notify pgrst,'reload schema';
