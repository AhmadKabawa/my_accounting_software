import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import '../domain/balance_adjustment.dart';

enum AdjustmentKeys implements AppKey {
  title(ar: 'تسوية أرصدة الأطراف', en: 'Party balance adjustments'),
  add(ar: 'تسوية جديدة', en: 'New adjustment'),
  edit(ar: 'تعديل التسوية', en: 'Edit adjustment'),
  detail(ar: 'تفاصيل التسوية', en: 'Adjustment details'),
  number(ar: 'الرقم', en: 'Number'),
  party(ar: 'الطرف', en: 'Party'),
  currency(ar: 'العملة', en: 'Currency'),
  side(ar: 'الجانب', en: 'Side'),
  debit(ar: 'مدين', en: 'Debit'),
  credit(ar: 'دائن', en: 'Credit'),
  amount(ar: 'المبلغ', en: 'Amount'),
  amountByCurrency(ar: 'المبلغ ضمن العملة', en: 'Amount within currency'),
  reason(ar: 'السبب', en: 'Reason'),
  status(ar: 'الحالة', en: 'Status'),
  date(ar: 'التاريخ', en: 'Date'),
  notes(ar: 'ملاحظات', en: 'Notes'),
  all(ar: 'الكل', en: 'All'),
  draft(ar: 'مسودة', en: 'Draft'),
  posted(ar: 'مرحّلة', en: 'Posted'),
  reversed(ar: 'معكوسة', en: 'Reversed'),
  search(ar: 'بحث بالرقم أو اسم الطرف', en: 'Search number or party name'),
  empty(ar: 'لا توجد تسويات', en: 'No adjustments'),
  noResults(ar: 'لا نتائج مطابقة', en: 'No matching adjustments'),
  clearFilters(ar: 'غيّر البحث أو الفلاتر', en: 'Change search or filters'),
  before(ar: 'قبل', en: 'Before'),
  delta(ar: 'التسوية', en: 'Adjustment'),
  after(ar: 'بعد', en: 'After'),
  unavailable(ar: 'غير متاح ضمن صلاحياتك', en: 'Unavailable in your scope'),
  saveDraft(ar: 'حفظ مسودة', en: 'Save draft'),
  post(ar: 'ترحيل', en: 'Post'),
  confirmPost(
    ar: 'ترحيل التسوية يؤثر مباشرة على دفتر الطرف. متابعة؟',
    en: 'Posting changes the party ledger. Continue?',
  ),
  reverse(ar: 'عكس', en: 'Reverse'),
  reverseReason(ar: 'سبب العكس', en: 'Reversal reason'),
  confirmReverse(
    ar: 'سيُنشأ قيد معاكس للتسوية. متابعة؟',
    en: 'An offsetting adjustment will be posted. Continue?',
  ),
  original(ar: 'التسوية الأصلية', en: 'Original adjustment'),
  reversal(ar: 'التسوية المعاكسة', en: 'Reversal adjustment'),
  nativeOnly(
    ar: 'المبلغ المرحّل بالعملة الأصلية دون سعر اليوم',
    en: 'Posted amount in native currency, without current-rate conversion',
  ),
  owedBy(ar: 'عليه', en: 'Owed to us'),
  owedTo(ar: 'له', en: 'Owed by us'),
  settled(ar: 'متوازن', en: 'Settled');

  const AdjustmentKeys({required this.ar, required this.en});
  @override
  final String ar, en;
  @override
  String get key => 'balanceAdjustment.${this.name}';
  static AdjustmentKeys sideKey(AdjustmentSide side) =>
      side == AdjustmentSide.debit ? debit : credit;
  static AdjustmentKeys statusKey(String? status) => switch (status) {
    'DRAFT' => draft,
    'POSTED' => posted,
    'REVERSED' => reversed,
    null => all,
    _ => unavailable,
  };
}
