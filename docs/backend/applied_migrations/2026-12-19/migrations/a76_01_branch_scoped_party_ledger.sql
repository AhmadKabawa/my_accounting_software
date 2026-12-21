-- A-76: عقد آمن لنطاق الفروع في أرصدة الأطراف.
-- المشكلة: سياسة party_ledger_entries.p_read كانت تفحص الصلاحية فقط (بلا فرع)،
-- فيرى المستخدم المقيَّد بفرع قيود وأرصدة كل الفروع عبر v_party_balances.
-- الحل: (1) دالة تشتق فرع القيد من مستنده المصدر، (2) تضييق السياسة، (3) View جديدة بالفرع.

-- (1) اشتقاق فرع القيد.
-- SECURITY DEFINER مبرَّرة: يجب قراءة المستند المصدر بصرف النظر عن صلاحية المستخدم على sales/payments...
-- وإلا فقيد مصدره محجوب يبدو "عاماً". تعيد رقم فرع فقط. search_path فارغ.
-- فحص الصلاحية الداخلي: من لا يملك صلاحيات قراءة الذمم أو غير المسجَّل يحصل على -1 (فرع غير موجود).
-- NULL = قيد عام بلا فرع (OPENING/ADJUSTMENT). -1 = مصدر مفقود (شذوذ بيانات) أو لا صلاحية → يُحجب.
create or replace function erp.ledger_entry_branch_id(p_source_type text, p_source_id bigint)
returns bigint
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when auth.uid() is null
      or not erp.has_any_permission(array['parties.view','accounting.view','finance.view','reports.view'])
      then -1::bigint
    when p_source_type = 'SALE'            then coalesce((select x.branch_id from public.sales x             where x.id = p_source_id), -1::bigint)
    when p_source_type = 'SALES_RETURN'    then coalesce((select x.branch_id from public.sales_returns x     where x.id = p_source_id), -1::bigint)
    when p_source_type = 'PURCHASE'        then coalesce((select x.branch_id from public.purchase_invoices x where x.id = p_source_id), -1::bigint)
    when p_source_type = 'PURCHASE_RETURN' then coalesce((select x.branch_id from public.purchase_returns x  where x.id = p_source_id), -1::bigint)
    when p_source_type = 'PAYMENT'         then coalesce((select x.branch_id from public.payments x         where x.id = p_source_id), -1::bigint)
    else null::bigint
  end;
$$;

revoke all on function erp.ledger_entry_branch_id(text, bigint) from public, anon;
grant execute on function erp.ledger_entry_branch_id(text, bigint) to authenticated;

-- (2) تضييق سياسة القراءة: الصلاحية + (قيد عام أو فرع مسموح للعرض).
drop policy if exists p_read on public.party_ledger_entries;
create policy p_read on public.party_ledger_entries
  for select to authenticated
  using (
    (select erp.has_any_permission(array['parties.view','accounting.view','finance.view','reports.view']))
    and (
      erp.ledger_entry_branch_id(source_type, source_id) is null
      or erp.can_access_branch(erp.ledger_entry_branch_id(source_type, source_id))
    )
  );

-- (3) الرصيد حسب (الطرف، العملة، الفرع). SECURITY INVOKER فتطبَّق RLS أعلاه.
-- لا جمع بين العملات. غياب الصف لا يعني صفراً. branch_id NULL = قيود عامة (افتتاحي/تسوية).
create or replace view public.v_party_balances_by_branch
with (security_invoker = true) as
select
  l.party_id,
  p.name          as party_name,
  p.party_type,
  l.currency_id,
  cu.code         as currency_code,
  erp.ledger_entry_branch_id(l.source_type, l.source_id) as branch_id,
  sum(l.debit)             as total_debit,
  sum(l.credit)            as total_credit,
  sum(l.debit - l.credit)  as balance,
  max(l.entry_date)        as last_entry_date,
  count(*)                 as entries_count
from public.party_ledger_entries l
left join public.parties p     on p.id  = l.party_id
left join public.currencies cu on cu.id = l.currency_id
group by l.party_id, p.name, p.party_type, l.currency_id, cu.code,
         erp.ledger_entry_branch_id(l.source_type, l.source_id);

revoke all on public.v_party_balances_by_branch from public, anon;
grant select on public.v_party_balances_by_branch to authenticated;

-- (4) توثيق دلالة الإشارة داخل القاعدة.
comment on view public.v_party_balances_by_branch is
  'رصيد الطرف حسب العملة والفرع. balance = sum(debit) - sum(credit). موجب = الطرف مدين لنا (ذمة مدينة: زبون). سالب = نحن مدينون له (ذمة دائنة: مورد أو سلفة مقبوضة). لا جمع بين العملات؛ غياب الصف لا يعني صفراً. branch_id NULL = قيود عامة بلا فرع (افتتاحي/تسوية)؛ -1 = مصدر مفقود (شذوذ، يراه مدير النظام فقط).';
comment on view public.v_party_balances is
  'رصيد الطرف حسب العملة على القيود المرئية للمستخدم فقط (RLS بالفرع). balance = sum(debit) - sum(credit): موجب = مدين لنا، سالب = نحن مدينون له. لرصيد حسب الفرع استخدم v_party_balances_by_branch. لا جمع بين العملات.';
comment on view public.v_financial_account_balances is
  'رصيد الحساب المالي بعملته. balance = sum(IN) - sum(OUT): موجب = رصيد متاح، سالب = سحب على المكشوف/عجز. الحسابات المرئية فقط حسب فرع الحساب (RLS). حساب بلا حركة يظهر برصيد 0 (هنا الصفر حقيقي لأن الحساب موجود)؛ لا جمع بين العملات.';
