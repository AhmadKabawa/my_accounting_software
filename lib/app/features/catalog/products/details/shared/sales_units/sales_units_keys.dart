import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum SalesUnitsKeys implements AppKey {
  tabSummary(ar: 'ملخص', en: 'Summary'),
  tabVariants(ar: 'المتغيرات', en: 'Variants'),
  tabPrice(ar: 'السعر', en: 'Price'),
  tabBarcode(ar: 'الباركود', en: 'Barcode'),
  tabQuantity(ar: 'الكمية', en: 'Quantity'),
  identityColumn(ar: 'المتغير', en: 'Variant'),

  draftSaveNotice(
    ar: 'تعديلات المتغيرات والباركود تنتظر زر الحفظ العام أسفل الشاشة.',
    en: 'Variant and barcode edits wait for the main Save button below.',
  ),
  immediateSaveNotice(
    ar: 'تعديلات الأسعار والتكلفة والقواعد تُحفظ فوراً على الخادم.',
    en: 'Price, cost, and rule changes are saved immediately on the server.',
  ),
  readOnlyTabNotice(
    ar: 'عرض الكميات المتوفرة — قراءة فقط.',
    en: 'Available stock quantities — read only.',
  ),
  pendingNewVariantsBanner(
    ar: '{count} متغيرات جديدة تظهر بعد الحفظ.',
    en: '{count} new variants will appear after saving.',
  ),

  searchHint(
    ar: 'بحث باللون أو المقاس أو SKU أو الباركود',
    en: 'Search color, size, SKU, or barcode',
  ),
  filterColor(ar: 'اللون', en: 'Color'),
  filterSize(ar: 'المقاس', en: 'Size'),
  filterStatus(ar: 'الحالة', en: 'Status'),
  statusActive(ar: 'فعال', en: 'Active'),
  statusInactive(ar: 'موقوف', en: 'Inactive'),

  sortColor(ar: 'اللون', en: 'Color'),
  sortSize(ar: 'المقاس', en: 'Size'),
  sortSku(ar: 'SKU', en: 'SKU'),
  sortStatus(ar: 'الحالة', en: 'Status'),
  viewMatrix(ar: 'مصفوفة', en: 'Matrix'),
  viewTable(ar: 'جدول', en: 'Table'),
  viewCards(ar: 'بطاقات', en: 'Cards'),
  generateVariants(ar: 'فتح مصفوفة التوليد', en: 'Open generation matrix'),
  controlUnavailable(ar: 'هذا الإجراء غير متاح في هذا التبويب.', en: 'This action is unavailable in this tab.'),
  matrixUnavailable(ar: 'لا توجد مصفوفة متاحة حالياً.', en: 'No matrix is currently available.'),
  addVariantFailed(ar: 'تعذر إضافة المتغير. تحقق من اختيار اللون والمقاس وأن التركيبة غير مكررة.', en: 'Could not add the variant. Check the selected color and size and ensure the combination is not duplicated.'),
  primaryActionPrice(ar: 'إكمال الأسعار المحددة', en: 'Complete selected prices'),
  primaryActionBarcode(ar: 'توليد باركود داخلي', en: 'Generate internal barcodes'),
  primaryActionQuantity(ar: 'عرض الكميات للقراءة فقط', en: 'View read-only quantities'),
  primaryActionSummary(ar: 'عرض الملخص', en: 'View summary'),

  filterRecordState(ar: 'الحفظ', en: 'Save state'),
  recordDraft(ar: 'مسودة', en: 'Draft'),
  recordSaved(ar: 'محفوظ', en: 'Saved'),
  filterBrokenRef(ar: 'لون أو مقاس معطوب', en: 'Broken color or size'),
  sortDraftsFirst(ar: 'المسودات أولاً', en: 'Drafts first'),
  bulkGenerateInternal(ar: 'توليد باركود داخلي للمحدد', en: 'Generate internal barcodes for selected'),
  bulkOperationSummary(ar: 'نُفِّذ: {executed}، تُخطّي: {skipped}. الأسباب: {reasons}', en: 'Executed: {executed}; skipped: {skipped}. Reasons: {reasons}'),
  bulkSkipProtected(ar: 'متغير محفوظ ومحمي', en: 'Protected saved variant'),
  bulkSkipAlreadyInState(ar: 'الحالة مطابقة بالفعل', en: 'Already in the requested state'),
  bulkSkipMissingRow(ar: 'لم يعد الصف موجوداً', en: 'Row no longer exists'),
  bulkSkipInvalidKey(ar: 'مفتاح صف غير صالح', en: 'Invalid row key'),
  bulkSkipDraftRequiresSave(ar: 'احفظ المنتج أولاً', en: 'Save the product first'),
  bulkSkipHasPrimary(ar: 'لدى المتغير باركود أساسي بالفعل', en: 'Variant already has a primary barcode'),
  bulkDraftSkippedMessage(ar: 'تم استثناء {count} مسودة من إجراءات التسعير. احفظ المنتج أولاً.', en: '{count} draft rows were skipped by price actions. Save the product first.'),
  confirmBulkBarcodeTitle(ar: 'معاينة توليد الباركود', en: 'Review barcode generation'),
  confirmBulkBarcodeMessage(ar: 'سيُطلب توليد باركود داخلي لـ {count} متغيرات لا تملك باركوداً أساسياً.', en: 'An internal barcode will be requested for {count} variants without a primary barcode.'),
  confirmBulkBarcodeImpact(ar: 'لن يُستبدل أي باركود أساسي موجود، وستنتظر التغييرات زر الحفظ العام.', en: 'Existing primary barcodes will not be replaced. Changes wait for the main Save action.'),
  bulkActivate(ar: 'تفعيل المحدد', en: 'Activate selected'),
  bulkDeactivate(ar: 'إيقاف المحدد', en: 'Deactivate selected'),
  confirmBulkDeactivateTitle(ar: 'معاينة إيقاف المتغيرات', en: 'Review variant deactivation'),
  confirmBulkDeactivateMessage(ar: 'سيتم إيقاف {count} متغيرات. لن تُحذف بياناتها أو سجلها.', en: '{count} variants will be deactivated. Their data and history will not be deleted.'),
  confirmBulkDeactivateImpact(ar: 'قد تتوقف هذه المتغيرات عن الظهور في عمليات البيع الجديدة.', en: 'These variants may no longer appear in new sales.'),
  selectRows(ar: 'تحديد', en: 'Select'),
  finishSelection(ar: 'إنهاء التحديد', en: 'Finish selection'),
  addNewVariant(ar: 'متغير جديد', en: 'New variant'),
  variantDetails(ar: 'تفاصيل المتغير', en: 'Variant details'),
  closeDetails(ar: 'إغلاق التفاصيل', en: 'Close details'),
  unsavedVariantEditsTitle(
    ar: 'تعديلات غير مطبقة',
    en: 'Unapplied edits',
  ),
  unsavedVariantEditsMessage(
    ar: 'لديك تعديلات غير مطبقة على هذا المتغير. هل تريد تجاهلها؟',
    en: 'You have unapplied edits on this variant. Discard them?',
  ),
  discardEdits(ar: 'تجاهل التعديلات', en: 'Discard edits'),
  keepEditing(ar: 'متابعة التعديل', en: 'Keep editing'),

  filterPriceList(ar: 'القائمة', en: 'Price list'),
  filterPriceSource(ar: 'المصدر', en: 'Source'),
  sourceManual(ar: 'يدوي', en: 'Manual'),
  sourceRule(ar: 'قاعدة', en: 'Rule'),
  sourceFactory(ar: 'مصنع', en: 'Factory'),
  sourceInternal(ar: 'داخلي', en: 'Internal'),
  filterMissingPrice(ar: 'بلا سعر', en: 'Missing price'),
  filterBelowCost(ar: 'تحت التكلفة', en: 'Below cost'),
  filterMissingCost(ar: 'بلا تكلفة', en: 'Missing cost'),
  filterNoRate(ar: 'بلا سعر صرف', en: 'Missing FX rate'),
  sortPrice(ar: 'السعر', en: 'Price'),
  sortMargin(ar: 'الهامش', en: 'Margin'),
  sortCost(ar: 'التكلفة', en: 'Cost'),
  completePrices(ar: 'إكمال الأسعار الناقصة', en: 'Complete missing prices'),
  completePricesCount(
    ar: 'إكمال الأسعار ({count})',
    en: 'Complete prices ({count})',
  ),
  pricingToolsMenu(ar: 'أدوات التسعير والتكلفة', en: 'Pricing & cost tools'),
  pricingRulesTool(ar: 'قواعد التسعير', en: 'Pricing rules'),
  marketCostHistoryTool(ar: 'سجل تكلفة السوق', en: 'Market cost log'),
  costCorrectionTool(ar: 'تصحيح التكلفة', en: 'Cost correction'),

  filterNoBarcode(ar: 'بلا باركود', en: 'No barcode'),
  filterBarcodeSource(ar: 'مصدر الباركود', en: 'Barcode source'),
  filterBarcodeEncoding(ar: 'الترميز', en: 'Encoding'),
  sortMissingFirst(ar: 'الناقص أولاً', en: 'Missing first'),
  completeBarcodesCount(
    ar: 'إكمال الباركود ({count})',
    en: 'Complete barcodes ({count})',
  ),
  barcodeCountColumn(ar: 'العدد', en: 'Count'),
  barcodeCountValue(ar: 'عدد الباركودات: {count}', en: 'Barcode count: {count}'),
  primaryBarcodeColumn(ar: 'الأساسي', en: 'Primary'),
  barcodeTypeColumn(ar: 'النوع', en: 'Type'),
  barcodeSourceColumn(ar: 'المصدر', en: 'Source'),

  scanFactoryBarcode(ar: 'مسح باركود المصنع', en: 'Scan factory barcode'),
  generateInternalBarcode(
    ar: 'توليد باركود داخلي',
    en: 'Generate internal barcode',
  ),
  addMarketCost(ar: 'تكلفة سوق', en: 'Market cost'),
  addMenuTooltip(ar: 'إجراءات الإضافة', en: 'Add actions'),

  availableQtyColumn(ar: 'المتوفر', en: 'Available'),
  filterOutOfStock(ar: 'نفد', en: 'Out of stock'),
  filterInStock(ar: 'متوفر', en: 'In stock'),
  sortLowestFirst(ar: 'الأقل أولاً', en: 'Lowest first'),
  quantityPermissionDenied(
    ar: 'لا تملك صلاحية عرض كميات المخزون.',
    en: 'You do not have permission to view stock quantities.',
  ),
  viewStateUnavailable(
    ar: 'تعذر تهيئة عرض وحدات البيع.',
    en: 'The Sales Units view could not be initialized.',
  ),
  summaryDescription(ar: 'حالة الأسعار والباركود والتكلفة والمتغيرات الموقوفة.', en: 'Overview of prices, barcodes, costs, and inactive variants.'),
  summaryNoPermission(ar: 'لا تملك صلاحية عرض ملخص وحدات البيع.', en: 'You do not have permission to view the sales units summary.'),
  summaryPricesTitle(ar: 'ملخص الأسعار حسب القائمة', en: 'Price summary by list'),
  summaryUnified(ar: 'موحّد', en: 'Unified'),
  summaryUnifiedExcept(ar: 'موحّد ما عدا', en: 'Unified except'),
  summaryVaried(ar: 'متفاوت', en: 'Varied'),
  summaryMissing(ar: 'ناقص', en: 'Missing'),
  summaryNoRate(ar: 'بلا سعر صرف', en: 'Missing exchange rate'),
  summaryLoadFailed(ar: 'تعذر تحميل بيانات القائمة', en: 'Price list data could not be loaded'),
  summaryMissingBarcode(ar: 'بلا باركود أساسي', en: 'Missing primary barcode'),
  summaryMissingCost(ar: 'بلا تكلفة', en: 'Missing cost'),
  summaryBelowCost(ar: 'تحت التكلفة', en: 'Below cost'),
  summaryInactive(ar: 'موقوف', en: 'Inactive'),
  summaryOpen(ar: 'عرض', en: 'View'),
  summaryUnavailable(ar: 'غير متاح', en: 'Unavailable'),
  summaryNoLists(ar: 'لا توجد قوائم أسعار فعالة.', en: 'No active price lists.');

  const SalesUnitsKeys({required this.ar, required this.en});

  @override
  final String ar;
  @override
  final String en;

  @override
  String get key => 'cat02.salesUnits.$name';
}
