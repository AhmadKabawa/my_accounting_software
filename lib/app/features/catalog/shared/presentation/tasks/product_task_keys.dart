import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductTaskKeys implements AppKey {
  quickActions(ar: 'إجراءات سريعة', en: 'Quick actions'),
  unavailable(ar: 'المهمة غير متاحة', en: 'Task unavailable'),
  rollupsUnavailable(ar: 'التجميع غير متاح', en: 'Summary unavailable'),
  shownMeasures(ar: 'قياسات المنتج الحالية', en: 'Current product measures'),
  showAllMeasures(ar: 'عرض كل القياسات', en: 'Show all measures'),
  hideExtraMeasures(ar: 'اختصار القياسات', en: 'Show fewer measures'),
  activityUnavailable(ar: 'سجل النشاط غير متاح', en: 'Activity unavailable'),
  identity(ar: 'هوية الموديل', en: 'Model identity'),
  dimensions(
    ar: '{colors} ألوان × {sizes} مقاسات · {active} فعال · {inactive} موقوف',
    en: '{colors} colors × {sizes} sizes · {active} active · {inactive} inactive',
  ),
  readOnly(ar: 'قراءة فقط', en: 'Read only'),
  accountingCost(ar: 'التكلفة المحاسبية', en: 'Accounting cost'),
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
  missingValues(ar: '{count} ناقصة', en: '{count} missing'),
  extraMeasures(ar: '+{count}', en: '+{count}'),
  currencyReference(ar: 'عملة {id}', en: 'Currency {id}'),
  unitReference(ar: 'وحدة {id}', en: 'Unit {id}'),
  outOfStock(ar: '{count} نافدة', en: '{count} out of stock'),
  purchaseUnitCost(ar: 'تكلفة الشراء للوحدة', en: 'Purchase unit cost'),
  lastPurchase(ar: 'آخر شراء', en: 'Last purchase'),
  recentActivity(ar: 'آخر التعديلات', en: 'Recent activity'),
  noActivity(ar: 'لا توجد تعديلات', en: 'No activity'),
  activityWholeProduct(ar: 'كل متغيرات المنتج', en: 'All product variants'),
  activityColors(ar: '{colors} · كل المقاسات', en: '{colors} · all sizes'),
  activitySizes(ar: '{sizes} · كل الألوان', en: '{sizes} · all colors'),
  activityColorSize(ar: '{colors} · {sizes}', en: '{colors} · {sizes}'),
  noVariants(ar: 'لا توجد متغيرات', en: 'No variants'),
  affectedVariants(ar: 'المتغيرات: {count}', en: 'Variants: {count}'),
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
