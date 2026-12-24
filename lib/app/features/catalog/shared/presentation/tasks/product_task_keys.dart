import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductTaskKeys implements AppKey {
  quickActions(ar: 'إجراءات سريعة', en: 'Quick actions'),
  preview(ar: 'معاينة المنتج', en: 'Product preview'),
  unavailable(ar: 'المهمة غير متاحة', en: 'Task unavailable'),
  rollupsUnavailable(ar: 'ملخص المنتج غير متاح', en: 'Summary unavailable'),
  shownMeasures(ar: 'ملخص المنتج', en: 'Product summary'),
  showAllMeasures(ar: 'عرض المزيد', en: 'Show more'),
  hideExtraMeasures(ar: 'عرض أقل', en: 'Show less'),
  showPriceDetails(
    ar: 'عرض تفاصيل السعر والقواعد',
    en: 'Show prices and rules',
  ),
  hidePriceDetails(
    ar: 'إخفاء تفاصيل السعر والقواعد',
    en: 'Hide prices and rules',
  ),
  activityUnavailable(ar: 'سجل النشاط غير متاح', en: 'Activity unavailable'),
  identity(ar: 'هوية الموديل', en: 'Model identity'),
  dimensions(
    ar: 'الألوان: {colors} · المقاسات: {sizes} · فعّالة: {active} · موقوفة: {inactive}',
    en: '{colors} colors × {sizes} sizes · {active} active · {inactive} inactive',
  ),
  readOnly(ar: 'قراءة فقط', en: 'Read only'),
  accountingCost(ar: 'التكلفة المحاسبية', en: 'Accounting cost'),
  costTab(ar: 'التكلفة', en: 'Cost'),
  history(ar: 'السجل', en: 'History'),
  switchTab(ar: 'تبديل الإجراء', en: 'Switch action'),
  discardAndSwitch(ar: 'تجاهل والتبديل', en: 'Discard and switch'),
  actorReference(ar: 'معرّف المستخدم: {id}', en: 'User ID: {id}'),
  previousValue(ar: 'قبل: {value}', en: 'Before: {value}'),
  updatedValue(ar: 'بعد: {value}', en: 'After: {value}'),
  price(ar: 'السعر', en: 'Price'),
  quantity(ar: 'الكمية', en: 'Quantity'),
  quantityActivityOnly(
    ar: 'تُعرض حركات المخزون للقراءة فقط.',
    en: 'Stock movements are read only.',
  ),
  status(ar: 'الحالة', en: 'Status'),
  barcode(ar: 'الباركود', en: 'Barcode'),
  unit(ar: 'الوحدة', en: 'Unit'),
  expandVariants(ar: 'عرض المتغيرات', en: 'Show variants'),
  collapseVariants(ar: 'إخفاء المتغيرات', en: 'Hide variants'),
  uniformValue(ar: '{value} · للكل', en: '{value} · all'),
  unknownValue(ar: 'غير معروف', en: 'Unknown'),
  missingValues(ar: 'بلا قيمة: {count}', en: '{count} missing'),
  extraMeasures(ar: '+{count}', en: '+{count}'),
  currencyReference(ar: 'عملة {id}', en: 'Currency {id}'),
  currencyUnavailable(ar: 'العملة غير متاحة', en: 'Currency unavailable'),
  unitReference(ar: 'وحدة {id}', en: 'Unit {id}'),
  stockAlert(ar: 'نافد', en: 'Out of stock'),
  priceAlert(ar: 'بلا سعر', en: 'No price'),
  outOfStock(ar: 'نافد: {count}', en: '{count} out of stock'),
  purchaseUnitCost(ar: 'تكلفة الشراء للوحدة', en: 'Purchase unit cost'),
  lastPurchase(ar: 'آخر شراء', en: 'Last purchase'),
  recentActivity(ar: 'آخر التعديلات', en: 'Recent activity'),
  noActivity(ar: 'لا توجد تعديلات', en: 'No activity'),
  activityWholeProduct(ar: 'كل متغيرات المنتج', en: 'All product variants'),
  activityColors(ar: '{colors} · كل المقاسات', en: '{colors} · all sizes'),
  activitySizes(ar: '{sizes} · كل الألوان', en: '{sizes} · all colors'),
  activityColorSize(ar: '{colors} · {sizes}', en: '{colors} · {sizes}'),
  noVariants(ar: 'لا توجد متغيرات', en: 'No variants'),
  selectedVariants(ar: '{count} محددة', en: '{count} selected'),
  editPrice(ar: 'تعديل السعر', en: 'Edit price'),
  editCost(ar: 'تعديل التكلفة', en: 'Edit cost'),
  affectedVariants(ar: 'المتغيرات: {count}', en: 'Variants: {count}'),
  batchImpact(
    ar: 'المتغيرات المتأثرة: {count} من {total}',
    en: '{count} of {total} variants will change',
  ),
  batchBarcode(
    ar: 'توليد الباركود الداخلي الناقص',
    en: 'Generate missing internal barcodes',
  ),
  batchSkipped(
    ar: 'المتغيرات التي لا تحتاج التغيير أو لا تسمح به: {count}.',
    en: '{count} variants in scope already match or cannot be changed.',
  ),
  batchSaved(ar: 'حُفظت تعديلات المتغيرات', en: 'Variant changes saved'),
  batchLimit(ar: 'اختر 500 متغير أو أقل', en: 'Select 500 variants or fewer'),
  activeVariant(ar: 'فعال', en: 'Active'),
  inactiveVariant(ar: 'موقوف', en: 'Inactive'),
  print(ar: 'طباعة', en: 'Print');

  const ProductTaskKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'catalog.productTask.$name';
}
