import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum StatementKeys implements AppKey {
  title(ar: 'كشف حساب الطرف', en: 'Party statement'),
  scoped(
    ar: 'ضمن فروعك والقيود العامة المصرح بها',
    en: 'Within your branches and authorized general entries',
  ),
  scopePending(
    ar: 'عرض الأرصدة بانتظار تحقق REST/JWT من صلاحيات الفروع (A-76).',
    en: 'Balance access awaits REST/JWT branch scope verification (A-76).',
  ),
  customer(ar: 'زبون', en: 'Customer'),
  supplier(ar: 'مورد', en: 'Supplier'),
  employee(ar: 'موظف', en: 'Employee'),
  phone(ar: 'الهاتف', en: 'Phone'),
  collect(ar: 'تحصيل', en: 'Collect'),
  pay(ar: 'دفعة', en: 'Pay'),
  adjust(ar: 'تسوية', en: 'Adjustment'),
  opening(ar: 'الرصيد الافتتاحي', en: 'Opening balance'),
  debit(ar: 'مدين', en: 'Debit'),
  credit(ar: 'دائن', en: 'Credit'),
  totalDebit(ar: 'مجموع المدين', en: 'Total debit'),
  totalCredit(ar: 'مجموع الدائن', en: 'Total credit'),
  closing(ar: 'الرصيد الختامي', en: 'Closing balance'),
  advanceBalance(ar: 'رصيد السلف المرئية', en: 'Visible advance balance'),
  owedBy(ar: 'عليه', en: 'Owed to us'),
  owedTo(ar: 'له', en: 'Owed by us'),
  settled(ar: 'متوازن', en: 'Settled'),
  date(ar: 'التاريخ', en: 'Date'),
  period(ar: 'الفترة', en: 'Period'),
  type(ar: 'نوع القيد', en: 'Entry type'),
  document(ar: 'المستند', en: 'Document'),
  amount(ar: 'المبلغ', en: 'Amount'),
  running(ar: 'الرصيد الجاري', en: 'Running balance'),
  runningHidden(
    ar: 'يظهر الرصيد الجاري عند الترتيب بالتاريخ تصاعدياً دون البحث أو فلتر النوع.',
    en: 'Running balance appears in ascending chronological order without search or type filter.',
  ),
  exportPdf(ar: 'تصدير PDF', en: 'Export PDF'),
  exportXlsx(ar: 'تصدير Excel', en: 'Export Excel'),
  exportCurrency(ar: 'العملة', en: 'Currency'),
  fullPeriodTotals(ar: 'إجماليات الفترة الكاملة', en: 'Full-period totals'),
  exportOrder(ar: 'الترتيب', en: 'Sort'),
  exportAscending(ar: 'تصاعدي', en: 'Ascending'),
  exportDescending(ar: 'تنازلي', en: 'Descending'),
  exportFailed(ar: 'تعذر تصدير الملف', en: 'Could not export the file'),
  exportScopeChanged(
    ar: 'تغيّر نطاق الكشف. أعد التصدير بالاختيارات الحالية.',
    en: 'The statement scope changed. Export again with the current selections.',
  ),
  openingEntry(ar: 'افتتاحي', en: 'Opening'),
  sale(ar: 'بيع', en: 'Sale'),
  saleReturn(ar: 'مرتجع بيع', en: 'Sales return'),
  purchase(ar: 'شراء', en: 'Purchase'),
  purchaseReturn(ar: 'مرتجع شراء', en: 'Purchase return'),
  payment(ar: 'سند', en: 'Payment'),
  advance(ar: 'سلفة', en: 'Advance'),
  adjustment(ar: 'تسوية', en: 'Adjustment'),
  search(ar: 'بحث برقم المستند', en: 'Search document number'),
  empty(ar: 'لا توجد حركة في الفترة', en: 'No movements in this period'),
  noCurrencies(
    ar: 'لا توجد عملات بحركة مرئية للطرف',
    en: 'No currencies with visible party movements',
  ),
  noResults(ar: 'لا نتائج مطابقة', en: 'No matching movements'),
  clearFilters(ar: 'غيّر البحث أو الفلاتر.', en: 'Change search or filters.'),
  openDocuments(ar: 'المستندات المفتوحة', en: 'Open documents'),
  openNotice(
    ar: 'المتبقي حسب المستندات المفتوحة؛ لا يخصم المرتجعات ولا يُستخدم لحساب الرصيد.',
    en: 'Open document remainder excludes return adjustments and does not determine ledger balance.',
  ),
  remaining(ar: 'المتبقي', en: 'Remaining'),
  due(ar: 'الاستحقاق', en: 'Due date'),
  overdue(ar: 'متأخر', en: 'Overdue'),
  advances(ar: 'السلف', en: 'Advances'),
  original(ar: 'الأصلي', en: 'Original'),
  applied(ar: 'المطبّق', en: 'Applied'),
  applyAdvance(ar: 'تطبيق سلفة', en: 'Apply advance'),
  advanceScope(
    ar: 'السلف المعروضة ضمن فروع القراءة؛ قد يستهلك الخادم سلفاً من فروع أخرى.',
    en: 'Displayed advances are within readable branches; the server may use advances from other branches.',
  ),
  advanceSelect(
    ar: 'اختر مستندات من فرع واحد ونوع واحد وبالعملة نفسها.',
    en: 'Choose documents of one type, branch and currency.',
  ),
  allocation(ar: 'المبلغ المطبّق', en: 'Amount to apply'),
  before(ar: 'قبل التطبيق', en: 'Before application'),
  after(ar: 'بعد التطبيق', en: 'After application'),
  documentRemainingAfter(
    ar: 'متبقي المستندات بعد التطبيق',
    en: 'Document remainder after application',
  ),
  advanceAfterRefresh(
    ar: 'يتحدد رصيد السلف بعد التطبيق وتحديث الكشف.',
    en: 'The advance balance is determined after application and refresh.',
  ),
  requested(ar: 'المطلوب', en: 'Requested'),
  available(ar: 'المتاح من الخادم', en: 'Available on server'),
  confirmApply(
    ar: 'تطبيق السلفة لا ينشئ حركة نقدية. متابعة؟',
    en: 'Applying an advance creates no cash movement. Continue?',
  ),
  unavailable(ar: 'غير متاح', en: 'Unavailable'),
  noDocuments(ar: 'لا توجد مستندات مفتوحة', en: 'No open documents'),
  noAdvances(
    ar: 'لا توجد سلف مرئية متبقية',
    en: 'No visible remaining advances',
  ),
  nativeOnly(
    ar: 'المبالغ بالعملة الأصلية؛ المقابل التاريخي غير متاح.',
    en: 'Native currency amounts; historical equivalent unavailable',
  );

  const StatementKeys({required this.ar, required this.en});
  @override
  final String ar, en;
  @override
  String get key => 'partyStatement.${this.name}';

  static AppKey entryType(String type) => switch (type) {
    'OPENING' => openingEntry,
    'SALE' => sale,
    'SALE_RETURN' => saleReturn,
    'PURCHASE' => purchase,
    'PURCHASE_RETURN' => purchaseReturn,
    'PAYMENT' => payment,
    'ADVANCE' => advance,
    'ADJUSTMENT' => adjustment,
    _ => unavailable,
  };
}
