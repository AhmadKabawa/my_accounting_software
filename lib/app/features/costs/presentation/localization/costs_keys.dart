import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum CostsKeys implements AppKey {
  costedProducts(ar: 'المنتجات ذات التكلفة', en: 'Products with costs'),
  baseCurrencyCosts(
    ar: 'بتكلفة بالعملة الأساسية',
    en: 'Costs in base currency',
  ),
  title(ar: 'التكاليف', en: 'Costs'),
  historyTitle(ar: 'سجل تعديلات التكلفة', en: 'Cost change history'),
  historyUnavailable(
    ar: 'سجل تعديلات التكلفة غير متاح.',
    en: 'Cost change history is unavailable.',
  ),
  scopeWholeProduct(ar: 'كل متغيرات المنتج', en: 'All product variants'),
  scopeColors(ar: '{colors} · كل المقاسات', en: '{colors} · all sizes'),
  scopeSizes(ar: '{sizes} · كل الألوان', en: '{sizes} · all colors'),
  scopeColorSizes(ar: '{colors} · {sizes}', en: '{colors} · {sizes}'),
  productSummaryUnavailable(
    ar: 'تجميع تكلفة المنتجات غير متاح.',
    en: 'Product cost summaries are unavailable.',
  ),
  legacyCostList(
    ar: 'عرض قائمة تكاليف المتغيرات',
    en: 'Show variant cost list',
  ),
  costDetailsTruncated(
    ar: 'تُعرض أول 500 نتيجة من تكاليف المتغيرات.',
    en: 'Showing the first 500 variant cost rows.',
  ),
  searchHint(ar: 'ابحث بالمنتج أو SKU', en: 'Search product or SKU'),
  productIdFilter(ar: 'معرّف المنتج', en: 'Product ID'),
  invalidProductId(
    ar: 'أدخل معرّف منتج صحيحًا.',
    en: 'Enter a valid product ID.',
  ),
  product(ar: 'المنتج', en: 'Product'),
  variant(ar: 'المتغير', en: 'Variant'),
  sku(ar: 'رمز SKU', en: 'SKU'),
  averageCost(ar: 'متوسط التكلفة', en: 'Average cost'),
  lastPurchaseCost(ar: 'آخر تكلفة شراء', en: 'Last purchase cost'),
  currency(ar: 'العملة', en: 'Currency'),
  updatedAt(ar: 'آخر تحديث', en: 'Updated at'),
  editCost(ar: 'تعديل التكلفة', en: 'Edit cost'),
  editModelCost(ar: 'تعديل تكلفة الموديل', en: 'Edit model cost'),
  reason(ar: 'السبب', en: 'Reason'),
  oldCost(ar: 'التكلفة السابقة بالعملة الأساسية', en: 'Previous base cost'),
  newCost(ar: 'التكلفة الجديدة بالعملة الأساسية', en: 'New base cost'),
  inputCost(ar: 'التكلفة المدخلة', en: 'Entered cost'),
  dateFrom(ar: 'من تاريخ', en: 'From date'),
  dateTo(ar: 'إلى تاريخ', en: 'To date'),
  allTargets(ar: 'كل الأهداف', en: 'All targets'),
  variantTarget(ar: 'متغير', en: 'Variant'),
  productTarget(ar: 'منتج', en: 'Product'),
  unknownTarget(ar: 'هدف غير معروف', en: 'Unknown target'),
  targetType(ar: 'نوع الهدف', en: 'Target type'),
  targetId(ar: 'الهدف', en: 'Target'),
  date(ar: 'التاريخ', en: 'Date'),
  affectedVariants(ar: 'عدد المتغيرات المتأثرة', en: 'Affected variants'),
  preview(ar: 'معاينة الأثر', en: 'Preview impact'),
  quantityOnHand(ar: 'الكمية المتاحة', en: 'Quantity on hand'),
  valuationDelta(ar: 'فرق قيمة المخزون', en: 'Inventory valuation delta'),
  save(ar: 'حفظ التكلفة', en: 'Save cost'),
  invalidCost(
    ar: 'أدخل تكلفة صحيحة لا تقل عن صفر وبحد أقصى 4 منازل عشرية',
    en: 'Enter a non-negative cost with up to 4 decimal places',
  ),
  reasonRequired(ar: 'سبب التعديل مطلوب', en: 'A reason is required'),
  reasonTooLong(
    ar: 'يجب ألا يتجاوز السبب 500 حرف',
    en: 'Reason must be 500 characters or fewer',
  ),
  empty(ar: 'لا توجد تكاليف', en: 'No costs'),
  emptyDescription(
    ar: 'ستظهر تكاليف متغيرات المنتجات هنا عند تسجيلها.',
    en: 'Product variant costs appear here once they are recorded.',
  ),
  noResults(ar: 'لا توجد تكاليف مطابقة', en: 'No matching costs'),
  historyEmpty(ar: 'لا توجد تعديلات تكلفة', en: 'No cost changes'),
  historyEmptyDescription(
    ar: 'ستظهر التعديلات المسجلة على تكاليف المنتجات هنا.',
    en: 'Recorded product cost changes appear here.',
  ),
  historyNoResults(
    ar: 'لا توجد تعديلات تكلفة مطابقة',
    en: 'No matching cost changes',
  ),
  clearFiltersHint(
    ar: 'امسح الفلاتر لتوسيع النتائج.',
    en: 'Clear the filters to see more results.',
  ),
  searchNarrow(ar: 'حدّد البحث أكثر', en: 'Narrow your search'),
  readOnly(
    ar: 'العرض فقط؛ لا تملك صلاحية تعديل التكلفة',
    en: 'Read only; you do not have permission to change costs',
  ),
  manualCostRate(ar: 'سعر يدوي: 1 USD =', en: 'Manual rate: 1 USD ='),
  manualCostRateInvalid(
    ar: 'السعر اليدوي خارج الحد المسموح أو السبب مفقود',
    en: 'Manual rate exceeds the allowed deviation or lacks a reason',
  ),
  currencyRequired(ar: 'اختر عملة نشطة', en: 'Choose an active currency'),
  previewBaseOnly(
    ar: 'معاينة الأثر متاحة عند اختيار العملة الأساسية فقط',
    en: 'Impact preview is available only in the base currency',
  ),
  viewDenied(
    ar: 'لا تملك صلاحية عرض بيانات التكلفة',
    en: 'You do not have permission to view cost data',
  ),
  previewUnavailable(
    ar: 'تعذرت معاينة الأثر؛ يمكنك إعادة المحاولة قبل الحفظ',
    en: 'Impact preview is unavailable; retry before saving',
  ),
  unsavedChanges(ar: 'لديك تغييرات غير محفوظة', en: 'You have unsaved changes');

  const CostsKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'costs.$name';
}
