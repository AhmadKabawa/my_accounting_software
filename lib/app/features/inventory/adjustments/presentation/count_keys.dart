import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import '../domain/count_failures.dart';
import '../domain/stock_adjustment.dart';

enum CountKeys implements AppKey {
  title(ar: 'تسويات الجرد', en: 'Stock adjustments'),
  add(ar: 'تسوية جديدة', en: 'New adjustment'),
  detail(ar: 'تسوية الجرد', en: 'Stock adjustment'),
  search(ar: 'رقم التسوية أو الملاحظات', en: 'Adjustment number or notes'),
  number(ar: 'رقم التسوية', en: 'Adjustment number'),
  warehouse(ar: 'المستودع', en: 'Warehouse'),
  date(ar: 'التاريخ', en: 'Date'),
  reason(ar: 'السبب', en: 'Reason'),
  notes(ar: 'ملاحظات', en: 'Notes'),
  creator(ar: 'أنشأها', en: 'Created by'),
  postedAt(ar: 'وقت الترحيل', en: 'Posted at'),
  status(ar: 'الحالة', en: 'Status'),
  type(ar: 'النوع', en: 'Type'),
  draft(ar: 'مسودة', en: 'Draft'),
  posted(ar: 'مرحّلة', en: 'Posted'),
  reversed(ar: 'معكوسة', en: 'Reversed'),
  cancelled(ar: 'ملغاة', en: 'Cancelled'),
  original(ar: 'أصلية', en: 'Original'),
  reversal(ar: 'عكسية', en: 'Reversal'),
  all(ar: 'الكل', en: 'All'),
  countCorrection(ar: 'تصحيح عدّ', en: 'Count correction'),
  damage(ar: 'تلف', en: 'Damage'),
  loss(ar: 'فقد', en: 'Loss'),
  found(ar: 'موجود', en: 'Found'),
  other(ar: 'أخرى', en: 'Other'),
  product(ar: 'المنتج', en: 'Product'),
  category(ar: 'التصنيف', en: 'Category'),
  addCategory(ar: 'إضافة حسب التصنيف', en: 'Add by category'),
  sku(ar: 'SKU', en: 'SKU'),
  expected(ar: 'المتوقع', en: 'Expected'),
  counted(ar: 'المعدود', en: 'Counted'),
  difference(ar: 'الفرق', en: 'Difference'),
  gain(ar: 'زيادة', en: 'Gain'),
  shortage(ar: 'نقص', en: 'Shortage'),
  matching(ar: 'مطابق', en: 'Matching'),
  uncounted(ar: 'لم يُعدّ', en: 'Not counted'),
  needCostPermission(
    ar: 'يلزم مستخدم بصلاحية التكاليف',
    en: 'A user with cost permission is required',
  ),
  unitCost(ar: 'تكلفة الوحدة', en: 'Unit cost'),
  itemCount(ar: 'عدد البنود', en: 'Line count'),
  net(ar: 'صافي الفرق', en: 'Net difference'),
  unitUnknown(ar: 'وحدة غير محددة', en: 'Unspecified unit'),
  save(ar: 'حفظ مسودة', en: 'Save draft'),
  post(ar: 'ترحيل', en: 'Post'),
  delete(ar: 'حذف المسودة', en: 'Delete draft'),
  reverse(ar: 'عكس', en: 'Reverse'),
  open(ar: 'فتح', en: 'Open'),
  edit(ar: 'تعديل', en: 'Edit'),
  refresh(ar: 'تحديث الأرصدة', en: 'Refresh balances'),
  confirmDelete(ar: 'هل تريد حذف المسودة؟', en: 'Delete this draft?'),
  confirmWarehouse(
    ar: 'تغيير المستودع سيمسح البنود. هل تتابع؟',
    en: 'Changing warehouse clears the lines. Continue?',
  ),
  confirmPost(
    ar: 'ترحيل {gain} زيادات و{loss} نواقص؟',
    en: 'Post {gain} gains and {loss} shortages?',
  ),
  confirmDrop(
    ar: 'لن تُحفظ {count} بنود غير معدودة. هل تتابع؟',
    en: '{count} uncounted lines will be omitted. Continue?',
  ),
  confirmReverse(
    ar: 'سيُنشأ مستند عكسي وحركات مقابلة.',
    en: 'A reversal document and opposite movements will be created.',
  ),
  reverseReason(ar: 'سبب العكس', en: 'Reversal reason'),
  unknownBarcode(ar: 'باركود غير معروف', en: 'Unknown barcode'),
  noDifference(ar: 'لا يوجد فرق لترحيله', en: 'No difference to post'),
  completeCounts(
    ar: 'أكمل عدّ البنود قبل الترحيل',
    en: 'Complete all counts before posting',
  ),
  valueOnPost(
    ar: 'تُحسب القيمة عند الترحيل',
    en: 'Value calculated on posting',
  ),
  empty(ar: 'لا تسويات جرد', en: 'No stock adjustments'),
  noResults(ar: 'لا نتائج', en: 'No results'),
  showMore(ar: 'عرض المزيد', en: 'Show more'),
  clearFilters(ar: 'امسح الفلاتر', en: 'Clear filters'),
  lineSearch(ar: 'بحث في البنود', en: 'Search lines'),
  movements(ar: 'حركات المخزون', en: 'Stock movements'),
  recent(ar: 'آخر إضافة', en: 'Last added'),
  color(ar: 'اللون', en: 'Color'),
  size(ar: 'المقاس', en: 'Size'),
  sort(ar: 'الترتيب', en: 'Sort'),
  postedOriginal(ar: 'مرحّلة أصلية', en: 'Posted originals'),
  noColor(ar: 'بلا لون', en: 'No color'),
  noSize(ar: 'بلا مقاس', en: 'No size'),
  invalidQuantity(ar: 'كمية غير صالحة', en: 'Invalid quantity'),
  saved(ar: 'حُفظت المسودة', en: 'Draft saved'),
  postedSuccess(ar: 'تم ترحيل التسوية', en: 'Adjustment posted'),
  deleted(ar: 'حُذفت المسودة', en: 'Draft deleted'),
  reversedSuccess(ar: 'تم عكس التسوية', en: 'Adjustment reversed');

  const CountKeys({required this.ar, required this.en});
  @override
  final String ar, en;
  @override
  String get key => 'stockAdjustment.$name';
  static CountKeys reasonKey(CountReason value) => switch (value) {
    CountReason.countCorrection => countCorrection,
    CountReason.damage => damage,
    CountReason.loss => loss,
    CountReason.found => found,
    CountReason.other => other,
  };
  static CountKeys statusKey(String value) => switch (value) {
    'DRAFT' => draft,
    'POSTED' => posted,
    'POSTED_ORIGINAL' => postedOriginal,
    'REVERSED' => reversed,
    _ => cancelled,
  };
  static AppKey filterKey(CountFilter f) => switch (f) {
    CountFilter.all => all,
    CountFilter.difference => difference,
    CountFilter.gain => gain,
    CountFilter.loss => shortage,
    CountFilter.match => matching,
    CountFilter.uncounted => uncounted,
    CountFilter.missingCost => CountFailureKeys.missingCost,
  };
}
