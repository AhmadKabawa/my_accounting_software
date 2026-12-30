do $baseline$ begin
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='erp.fiscal_period_guard()'::regprocedure)='1139c78cb2b54cb8d28d79b8cb3eda77', 'Fiscal period guard baseline changed';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='erp.journal_guard()'::regprocedure)='326a69e1ace2dacca0522d8b5455183f', 'Journal guard baseline changed';
  assert to_regprocedure('public.set_fiscal_period_status(bigint,text,text)') is null;
end $baseline$;

alter table public.fiscal_periods add column reopened_by uuid, add column reopened_at timestamptz;

create function erp.require_global_fiscal_transition() returns void
language plpgsql volatile security definer set search_path='' as $permission$
begin
  perform erp.require_perm(array['accounting.manage']);
  perform erp.require_perm(array['accounting.post']);
  if auth.uid() is not null and exists(select 1 from public.branches b where b.is_active and not erp.can_access_branch(b.id,true)) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Fiscal status changes require every active branch');
  end if;
  if current_setting('transaction_isolation')<>'read committed' then
    raise exception using errcode='25001',message='Fiscal status changes require READ COMMITTED';
  end if;
end $permission$;

create or replace function erp.fiscal_period_guard() returns trigger
language plpgsql volatile security definer set search_path='' as $period$
declare draft_count bigint;
begin
  if tg_op='DELETE' then
    if old.status='LOCKED' then perform erp.raise_err('ERP13','PERIOD_LOCKED','Locked fiscal period'); end if;
    return old;
  end if;
  if tg_op='INSERT' then
    new.reopened_by:=null; new.reopened_at:=null;
    new.closed_by:=null; new.closed_at:=null;
    if new.status<>'OPEN' then
      perform erp.require_global_fiscal_transition();
      new.closed_by:=auth.uid(); new.closed_at:=clock_timestamp();
    end if;
    return new;
  end if;
  if old.status='LOCKED' then perform erp.raise_err('ERP13','PERIOD_LOCKED','Locked fiscal period'); end if;
  new.closed_by:=old.closed_by; new.closed_at:=old.closed_at;
  new.reopened_by:=old.reopened_by; new.reopened_at:=old.reopened_at;
  if new.status is distinct from old.status then
    perform erp.require_global_fiscal_transition();
    if new.status in ('CLOSED','LOCKED') then
      -- UPDATE already locks this fiscal period. Journal drafts acquire a conflicting
      -- share lock before insert/move, and cannot enter after this count.
      select count(*) into draft_count from public.journal_entries
        where fiscal_period_id=old.id and status='DRAFT';
      if draft_count<>0 then
        perform erp.raise_err('ERP08','PERIOD_CLOSED','Draft journals prevent closing',format('FISCAL_PERIOD_HAS_DRAFTS:%s',draft_count));
      end if;
      new.closed_by:=auth.uid(); new.closed_at:=clock_timestamp();
    elsif new.status='OPEN' then
      new.closed_by:=null; new.closed_at:=null;
      new.reopened_by:=auth.uid(); new.reopened_at:=clock_timestamp();
    end if;
  end if;
  return new;
end $period$;

create trigger acc03_guard_fiscal_insert before insert on public.fiscal_periods
for each row execute function erp.fiscal_period_guard();

CREATE OR REPLACE FUNCTION erp.journal_guard()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  p public.fiscal_periods; v_cnt int; v_d numeric; v_c numeric; v_bad int; v_orig text;
begin
  select * into p from public.fiscal_periods where id=new.fiscal_period_id for share;
  if p.id is null then perform erp.raise_err('ERP08','PERIOD_CLOSED','Accounting period unavailable'); end if;
  if p.status<>'OPEN' and (tg_op='INSERT' or new.fiscal_period_id is distinct from old.fiscal_period_id) then
    perform erp.raise_err('ERP08','PERIOD_CLOSED','Cannot create or move a draft into a closed period');
  end if;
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

create function public.set_fiscal_period_status(p_period bigint,p_expected_status text,p_status text)
returns jsonb language plpgsql volatile security definer set search_path='' as $status$
declare f public.fiscal_periods; draft_count bigint;
begin
  perform erp.require_global_fiscal_transition();
  if p_expected_status is null or p_status is null or p_status not in ('OPEN','CLOSED','LOCKED') then
    perform erp.raise_err('ERP22','INVALID_STATE','Fiscal period status is invalid');
  end if;
  select * into f from public.fiscal_periods where id=p_period for no key update;
  if f.id is null then perform erp.raise_err('ERP22','INVALID_STATE','Fiscal period unavailable'); end if;
  if f.status is distinct from p_expected_status then
    perform erp.raise_err('ERP22','INVALID_STATE','Fiscal period state changed','FISCAL_PERIOD_STATE_CHANGED');
  end if;
  select count(*) into draft_count from public.journal_entries where fiscal_period_id=f.id and status='DRAFT';
  if f.status=p_status then
    return jsonb_build_object('period_id',f.id,'status',f.status,'draft_count',draft_count,'changed',false);
  end if;
  if f.status='LOCKED' then perform erp.raise_err('ERP13','PERIOD_LOCKED','Locked fiscal period'); end if;
  if p_status in ('CLOSED','LOCKED') and draft_count<>0 then
    return jsonb_build_object('period_id',f.id,'status',f.status,'draft_count',draft_count,'changed',false,'blocked','DRAFT_JOURNALS');
  end if;
  update public.fiscal_periods set status=p_status where id=f.id returning * into f;
  return jsonb_build_object('period_id',f.id,'status',f.status,'draft_count',draft_count,'changed',true,
    'closed_by',f.closed_by,'closed_at',f.closed_at,'reopened_by',f.reopened_by,'reopened_at',f.reopened_at);
end $status$;
revoke execute on function erp.require_global_fiscal_transition() from public,anon,authenticated;
revoke execute on function public.set_fiscal_period_status(bigint,text,text) from public,anon;
grant execute on function public.set_fiscal_period_status(bigint,text,text) to authenticated,service_role;
notify pgrst,'reload schema';
