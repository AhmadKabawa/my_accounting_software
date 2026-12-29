import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum InventoryKeys implements AppKey {
  searchStock(
    ar: 'ابحث بالمنتج أو الرمز أو التحويل',
    en: 'Search stock, SKU or transfer',
  ),
  searchHistory(
    ar: 'ابحث بنوع الحركة أو المرجع',
    en: 'Search movement type or reference',
  ),
  lowRows(ar: 'أصناف منخفضة حسب المستودع', en: 'Low stock by warehouse'),
  transitRows(ar: 'سطور تحويل بالطريق', en: 'Transfer lines in transit'),
  title(ar: 'أرصدة المخزون', en: 'Stock balances'),
  history(ar: 'حركة المتغير', en: 'Variant movements'),
  balances(ar: 'الأرصدة', en: 'Balances'),
  low(ar: 'منخفض', en: 'Low stock'),
  transit(ar: 'بالطريق', en: 'In transit'),
  product(ar: 'المنتج', en: 'Product'),
  variant(ar: 'المتغير', en: 'Variant'),
  sku(ar: 'SKU', en: 'SKU'),
  warehouse(ar: 'المستودع', en: 'Warehouse'),
  damaged(ar: 'التالف', en: 'Damaged warehouse'),
  available(ar: 'المتوفر', en: 'Available'),
  reserved(ar: 'المحجوز', en: 'Reserved'),
  minimum(ar: 'الحد الأدنى', en: 'Minimum'),
  shortage(ar: 'النقص', en: 'Shortage'),
  quantity(ar: 'الكمية', en: 'Quantity'),
  date(ar: 'التاريخ', en: 'Date'),
  type(ar: 'النوع', en: 'Type'),
  source(ar: 'المصدر', en: 'Source'),
  purchase(ar: 'فاتورة شراء', en: 'Purchase invoice'),
  inDirection(ar: 'وارد', en: 'In'),
  outDirection(ar: 'صادر', en: 'Out'),
  cost(ar: 'تكلفة الوحدة', en: 'Unit cost'),
  historySummaryUnavailable(
    ar: 'تعذّر تحميل ملخص المتوفر. الحركات المعروضة مستقلة عن الملخص.',
    en: 'Available stock summary could not be loaded. Movement rows remain available.',
  ),
  historyCostsUnavailable(
    ar: 'تعذّر تحميل تكلفة الوحدة. القيم غير المتاحة لا تعني صفراً.',
    en: 'Unit costs could not be loaded. Unavailable values are not zero.',
  ),
  historyDetailsUnavailable(
    ar: 'تعذّر تحميل ملخص المتوفر وتكلفة الوحدة. الحركات المعروضة ما زالت متاحة.',
    en: 'Available stock summary and unit costs could not be loaded. Movement rows remain available.',
  ),
  noRows(ar: 'لا توجد أرصدة', en: 'No stock balances'),
  noMoves(ar: 'لا توجد حركات في الفترة', en: 'No movements in this period'),
  noTransit(ar: 'لا توجد تحويلات بالطريق', en: 'No transfers in transit'),
  noLow(ar: 'لا توجد أصناف منخفضة', en: 'No low stock'),
  noResults(ar: 'لا نتائج للفلاتر', en: 'No filter results'),
  clear(ar: 'جرّب تغيير الفلاتر', en: 'Try changing the filters'),
  scoped(ar: 'المستودعات المسموح بها فقط', en: 'Accessible warehouses only'),
  outsideScope(ar: 'مستودع خارج النطاق', en: 'Warehouse outside scope'),
  purchaseIn(ar: 'شراء', en: 'Purchase'),
  saleOut(ar: 'بيع', en: 'Sale'),
  transferIn(ar: 'تحويل وارد', en: 'Transfer in'),
  transferOut(ar: 'تحويل صادر', en: 'Transfer out'),
  adjustmentIn(ar: 'تسوية واردة', en: 'Adjustment in'),
  adjustmentOut(ar: 'تسوية صادرة', en: 'Adjustment out'),
  salesReturn(ar: 'مرتجع بيع', en: 'Sales return'),
  purchaseReturn(ar: 'مرتجع شراء', en: 'Purchase return'),
  opening(ar: 'رصيد افتتاحي', en: 'Opening balance'),
  overviewSubtitle(
    ar: 'إدارة الأرصدة والحركات والعمليات المخزنية من مكان واحد.',
    en: 'Manage stock balances, movements and inventory operations in one place.',
  ),
  overviewSearch(ar: 'البحث في أقسام المخزون', en: 'Search inventory sections'),
  overviewSearchHint(
    ar: 'ابحث عن الأرصدة أو التحويلات أو الجرد...',
    en: 'Search balances, transfers or stock counts...',
  ),
  overviewNoResults(
    ar: 'لا توجد أقسام مطابقة',
    en: 'No matching inventory sections',
  ),
  overviewStockGroup(ar: 'الأرصدة والمتابعة', en: 'Stock and monitoring'),
  overviewOperationsGroup(ar: 'العمليات المخزنية', en: 'Inventory operations'),
  overviewBalancesDescription(
    ar: 'عرض الكميات المتاحة والمحجوزة حسب المستودع.',
    en: 'View available and reserved quantities by warehouse.',
  ),
  overviewDamagedDescription(
    ar: 'متابعة الأصناف الموجودة في مستودع التالف.',
    en: 'Review items held in the damaged-goods warehouse.',
  ),
  overviewReorderDescription(
    ar: 'متابعة حدود إعادة الطلب والأصناف التي تحتاج إلى إعادة التزويد.',
    en: 'Review reorder thresholds and items that need replenishment.',
  ),
  overviewTransfersDescription(
    ar: 'إنشاء ومتابعة التحويلات بين المستودعات.',
    en: 'Create and track transfers between warehouses.',
  ),
  overviewCountsDescription(
    ar: 'تنفيذ الجرد وتسويات الكميات المخزنية.',
    en: 'Run stock counts and quantity adjustments.',
  );

  const InventoryKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'inventory.$name';
}
