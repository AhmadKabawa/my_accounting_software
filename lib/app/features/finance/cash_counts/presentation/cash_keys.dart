import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum CashCountKeys implements AppKey {
  confirm(
    ar: 'ستتغيّر حركة الصندوق. راجع المبالغ والسبب قبل التأكيد.',
    en: 'This affects the cash ledger. Check amounts and reason before confirming.',
  ),

  title(ar: 'جرد الصندوق', en: 'Cash counts'),
  description(
    ar: 'عدّ النقد خارج وردية الكاشير',
    en: 'Count cash outside a POS shift',
  ),
  date(ar: 'تاريخ العدّ', en: 'Count date'),
  kind(ar: 'الحالة', en: 'Status'),
  number(ar: 'الرقم والصندوق', en: 'Number and cash account'),
  value(ar: 'الفرق', en: 'Variance'),
  all(ar: 'الكل', en: 'All'),
  draft(ar: 'مسودة', en: 'Draft'),
  posted(ar: 'مرحّل', en: 'Posted'),
  cancelled(ar: 'ملغى', en: 'Cancelled'),
  reversed(ar: 'معكوس', en: 'Reversed'),
  add(ar: 'جرد جديد', en: 'New count'),
  empty(ar: 'لا توجد عمليات جرد', en: 'No cash counts'),
  search(ar: 'بحث باسم الصندوق', en: 'Search cash accounts'),
  account(ar: 'الصندوق', en: 'Cash account'),
  expected(ar: 'الرصيد المتوقع', en: 'Expected balance'),
  counted(ar: 'النقد المعدود', en: 'Counted cash'),
  reason(ar: 'سبب الفرق', en: 'Variance reason'),
  reverseReason(ar: 'سبب العكس', en: 'Reversal reason'),
  post(ar: 'ترحيل الجرد', en: 'Post count'),
  reverse(ar: 'عكس الجرد', en: 'Reverse count'),
  retry(ar: 'إعادة المحاولة', en: 'Retry'),
  close(ar: 'إغلاق', en: 'Close'),
  noCash(
    ar: 'لا يوجد صندوق نشط في الفرع',
    en: 'No active cash accounts in this branch',
  ),
  stale(
    ar: 'تغيّر الرصيد. أعد العدّ وأنشئ مسودة جديدة.',
    en: 'Balance changed. Recount and create a new draft.',
  ),
  uncertain(
    ar: 'تعذّر تأكيد العملية. راجع حالة الجرد قبل المتابعة.',
    en: 'Could not confirm the operation. Review the count before continuing.',
  );

  const CashCountKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  static CashCountKeys kindLabel(String code) => switch (code) {
    'DRAFT' => draft,
    'POSTED' => posted,
    'REVERSED' => reversed,
    _ => cancelled,
  };
  @override
  String get key => 'cash.$name';
}
