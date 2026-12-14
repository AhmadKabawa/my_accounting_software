import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum SalesUnitsReportKeys implements AppKey {
  bulkActivate(ar: 'تفعيل', en: 'Activate'),
  bulkDeactivate(ar: 'إيقاف', en: 'Deactivate'),
  bulkDeactivateTitle(
    ar: 'إيقاف المتغيرات المحددة',
    en: 'Deactivate selected variants',
  ),
  bulkDeactivateImpact(
    ar: 'سيتم إيقاف {affected} متغير فعال وتجاهل {skipped} غير متاح للتعطيل. التعديل ينتظر زر الحفظ العام.',
    en: '{affected} active variants will be deactivated ({skipped} skipped). This waits for the main Save button.',
  ),
  bulkGenerateBarcode(ar: 'توليد باركود', en: 'Generate barcode'),
  bulkGenerateBarcodeTitle(
    ar: 'توليد باركود داخلي للمحدد',
    en: 'Generate internal barcodes for selected',
  ),
  bulkGenerateBarcodeImpact(
    ar: 'سيتم طلب باركود داخلي لـ {affected} متغير بلا باركود أساسي وتجاهل {skipped}. التعديل ينتظر زر الحفظ العام.',
    en: 'Internal barcodes will be requested for {affected} variants without a primary barcode ({skipped} skipped). This waits for the main Save button.',
  ),
  bulkPrint(ar: 'طباعة', en: 'Print'),

  matrixCellEmpty(
    ar: 'فارغة — انقر لتوليد متغير',
    en: 'Empty — click to create variant',
  ),
  matrixCellDraft(ar: 'جديدة غير محفوظة', en: 'New unsaved'),
  matrixCellActive(ar: 'فعالة', en: 'Active'),
  matrixCellInactive(ar: 'موقوفة', en: 'Inactive'),
  matrixCellOpenDetails(ar: 'فتح تفاصيل المتغير', en: 'Open variant details'),

  summaryPricingTitle(
    ar: 'حالة التسعير لكل قائمة',
    en: 'Pricing status by price list',
  ),
  summaryGapsTitle(
    ar: 'النواقص والتنبيهات',
    en: 'Missing items & alerts',
  ),
  summaryStatusUnified(ar: 'موحّد', en: 'Uniform'),
  summaryStatusUnifiedExcept(
    ar: 'موحّد ما عدا {exceptions}',
    en: 'Uniform except {exceptions}',
  ),
  summaryStatusVaried(ar: 'متفاوت', en: 'Varied'),
  summaryStatusMissing(ar: 'ناقص ({count})', en: 'Missing ({count})'),
  summaryStatusLoadFailed(ar: 'تعذر التحميل', en: 'Load failed'),
  summaryMissingBarcodes(
    ar: 'متغيرات بلا باركود أساسي',
    en: 'Variants without primary barcode',
  ),
  summaryMissingCosts(
    ar: 'متغيرات بلا تكلفة',
    en: 'Variants without cost',
  ),
  summaryBelowCost(
    ar: 'متغيرات بسعر أقل من التكلفة',
    en: 'Variants priced below cost',
  ),
  summaryInactiveVariants(
    ar: 'متغيرات موقوفة',
    en: 'Inactive variants',
  ),
  summaryNoRate(
    ar: 'متغيرات بلا سعر صرف',
    en: 'Variants missing exchange rate',
  ),
  summaryCountValue(ar: '{count} متغير', en: '{count} variants'),
  summaryAllClear(ar: 'لا توجد نواقص مسجلة', en: 'No issues recorded'),
  summaryOpenTab(ar: 'فتح', en: 'Open');

  const SalesUnitsReportKeys({required this.ar, required this.en});

  @override
  final String ar;
  @override
  final String en;

  @override
  String get key => 'cat02.salesUnitsReport.$name';
}
