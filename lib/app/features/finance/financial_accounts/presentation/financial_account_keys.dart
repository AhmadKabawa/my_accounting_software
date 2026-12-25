import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum FinancialAccountKeys implements AppKey {
  accounts(ar: 'الحسابات المالية', en: 'Financial accounts'),
  add(ar: 'حساب مالي جديد', en: 'New financial account'),
  edit(ar: 'تعديل', en: 'Edit'),
  name(ar: 'اسم الحساب', en: 'Account name'),
  type(ar: 'نوع الحساب', en: 'Account type'),
  cash(ar: 'صندوق', en: 'Cash'),
  bank(ar: 'بنك', en: 'Bank'),
  cashSource(ar: 'عملة الصندوق', en: 'Cashbox currency'),
  bankSource(ar: 'الحساب البنكي', en: 'Bank account'),
  currency(ar: 'العملة', en: 'Currency'),
  branch(ar: 'الفرع', en: 'Branch'),
  global(ar: 'بلا فرع', en: 'No branch'),
  glAccount(ar: 'حساب الدليل', en: 'GL account'),
  sourceHint(
    ar: 'اختر صندوقاً أو حساباً بنكياً فعالاً؛ تُحدد العملة والفرع من المصدر المختار.',
    en: 'Choose an active cashbox or bank account; currency and branch come from that source.',
  ),
  glAccountHint(
    ar: 'الربط يحدد حساب الأستاذ المستخدم عند الترحيل المحاسبي.',
    en: 'This mapping selects the general-ledger account used for accounting postings.',
  ),
  clearMapping(ar: 'إزالة الربط المحاسبي', en: 'Clear GL mapping'),
  missingGl(ar: 'لا ربط محاسبي؛ قد يفشل الترحيل بـERP09.',
      en: 'No GL mapping; posting may fail with ERP09.'),
  balance(ar: 'الرصيد', en: 'Balance'),
  totalIn(ar: 'الوارد', en: 'Total in'),
  totalOut(ar: 'الصادر', en: 'Total out'),
  balanceUnavailable(ar: 'الرصيد غير متاح بصلاحياتك أو لم يرجعه الخادم.',
    en: 'The balance is not permitted or was not returned by the server.'),
  sourceFixed(ar: 'النوع والفرع والعملة والمصدر ثابتة بعد الإنشاء.',
    en: 'Type, branch, currency and source are fixed after creation.'),
  unknown(ar: 'مرجع غير متاح', en: 'Reference unavailable'),
  active(ar: 'فعّال', en: 'Active'),
  inactive(ar: 'معطّل', en: 'Inactive'),
  status(ar: 'الحالة', en: 'Status'),
  readOnly(ar: 'قراءة فقط', en: 'Read only'),
  search(ar: 'بحث باسم الحساب', en: 'Search by account name'),
  empty(ar: 'لا حسابات مالية', en: 'No financial accounts'),
  noResults(ar: 'لا نتائج مطابقة', en: 'No matching results'),
  emptyDescription(ar: 'غيّر البحث أو أضف حساباً من مصدر فعّال.',
    en: 'Change the search or add an account from an active source.'),
  all(ar: 'الكل', en: 'All'),
  activate(ar: 'تفعيل', en: 'Activate'),
  deactivate(ar: 'تعطيل', en: 'Deactivate'),
  confirmStatus(ar: 'لن تُحذف الحركات أو يتغير الرصيد. قد يتوقف استخدام الحساب.',
    en: 'Movements and balances remain; use of the account may be blocked.'),
  changed(ar: 'تم تغيير الحالة', en: 'Status updated'),
  invalid(ar: 'اختر مصدر الحساب وأدخل اسمه.', en: 'Select a source and name.');

  const FinancialAccountKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'finance.financialAccounts.${toString().split('.').last}';
}

