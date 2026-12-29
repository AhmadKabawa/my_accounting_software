import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum InventoryKeys implements AppKey {
  stockActions(ar: 'إجراءات المخزون', en: 'Inventory actions'),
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
  variantCount(ar: 'عدد المتغيرات', en: 'Variant count'),
  sku(ar: 'SKU', en: 'SKU'),
  warehouse(ar: 'المستودع', en: 'Warehouse'),
  damaged(ar: 'التالف', en: 'Damaged warehouse'),
  available(ar: 'المتوفر', en: 'Available'),
  productBalanceUnavailable(
    ar: 'تعذّر التحقق من إجمالي رصيد المنتج.',
    en: 'The complete product balance is unavailable.',
  ),
  productBalanceUnknownUnits(
    ar: 'الأرصدة التي بلا وحدة معروفة تظهر في التفصيل فقط.',
    en: 'Balances without a known unit appear in the details only.',
  ),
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
  opening(ar: 'رصيد افتتاحي', en: 'Opening balance');

  const InventoryKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'inventory.$name';
}
