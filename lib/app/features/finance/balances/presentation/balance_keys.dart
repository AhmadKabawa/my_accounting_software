import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum BalanceKeys implements AppKey {
  paySupplier(ar: 'دفعة', en: 'Pay supplier'),
  collectCustomer(ar: 'تحصيل', en: 'Collect payment'),
  customerRows(ar: 'أرصدة الزبائن', en: 'Customer balance rows'),
  supplierRows(ar: 'أرصدة الموردين', en: 'Supplier balance rows'),
  accountRows(ar: 'أرصدة الحسابات', en: 'Account balance rows'),
  title(ar: 'الأرصدة', en: 'Balances'),
  customers(ar: 'الزبائن', en: 'Customers'),
  suppliers(ar: 'الموردون', en: 'Suppliers'),
  accounts(ar: 'الحسابات المالية', en: 'Financial accounts'),
  name(ar: 'الاسم', en: 'Name'),
  type(ar: 'النوع', en: 'Type'),
  currency(ar: 'العملة', en: 'Currency'),
  branch(ar: 'الفرع', en: 'Branch'),
  anomaly(ar: 'مصدر قيد غير محدد', en: 'Unresolved ledger source'),
  general(ar: 'عام / بلا فرع', en: 'General / no branch'),
  debit(ar: 'إجمالي المدين', en: 'Total debit'),
  credit(ar: 'إجمالي الدائن', en: 'Total credit'),
  incoming(ar: 'إجمالي الداخل', en: 'Total in'),
  outgoing(ar: 'إجمالي الخارج', en: 'Total out'),
  net(ar: 'الرصيد الصافي', en: 'Net balance'),
  lastDate(ar: 'آخر حركة', en: 'Last movement'),
  status(ar: 'الحالة', en: 'Status'),
  active(ar: 'فعال', en: 'Active'),
  inactive(ar: 'معطل', en: 'Inactive'),
  person(ar: 'شخص', en: 'Person'),
  company(ar: 'شركة', en: 'Company'),
  cash(ar: 'نقدي', en: 'Cash'),
  bank(ar: 'بنكي', en: 'Bank'),
  search(ar: 'بحث بالاسم', en: 'Search by name'),
  empty(ar: 'لا توجد أرصدة ضمن النطاق', en: 'No balances in scope'),
  emptyDescription(
    ar: 'غياب صف الرصيد لا يعني صفراً.',
    en: 'A missing balance row is not zero.',
  ),
  noResults(ar: 'لا نتائج مطابقة', en: 'No matching results'),
  clearFilters(ar: 'غيّر البحث أو الفلاتر.', en: 'Change search or filters.'),
  scoped(
    ar: 'الأرصدة ضمن نطاق الوصول ولكل عملة على حدة.',
    en: 'Balances are access-scoped and per currency.',
  ),
  partySign(
    ar: 'الموجب عليه لنا، والسالب له علينا.',
    en: 'Positive: owed to us; negative: owed by us.',
  ),
  accountSign(
    ar: 'الموجب متاح، والسالب عجز.',
    en: 'Positive: available; negative: deficit.',
  ),
  scopePending(
    ar: 'عرض الأرصدة لهذا النطاق بانتظار تحقق REST/JWT من صلاحيات الفروع (A-76). لم تُطلب بيانات مالية.',
    en: 'Balance access for this scope awaits REST/JWT branch verification (A-76). No financial data has been requested.',
  );

  const BalanceKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'financeBalances.${this.name}';
}
