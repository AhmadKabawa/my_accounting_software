import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum SalesUnitsKeys implements AppKey {
  panelTitle(ar: 'لوحة التحكم', en: 'Control panel'),
  panelAll(ar: 'الكل', en: 'All'),
  panelTask(ar: 'المهمة', en: 'Task'),
  panelSelected(ar: 'المحدد', en: 'Selected'),
  panelRun(ar: 'تنفيذ', en: 'Apply'),
  panelAmount(ar: 'السعر', en: 'Price'),
  panelNoTargets(
    ar: 'حدد عنصراً محفوظاً واحداً على الأقل',
    en: 'Select at least one saved item',
  ),
  panelMixedColors(
    ar: 'حدد عناصر من لون واحد',
    en: 'Select items of one color',
  ),
  panelImpact(ar: 'سيُطبَّق على', en: 'Applies to'),
  panelExcluded(ar: 'مستثنى غير محفوظ', en: 'Unsaved, excluded'),
  panelClose(ar: 'إغلاق', en: 'Close'),
  tabSummary(ar: 'ملخص', en: 'Summary'),
  tabVariants(ar: 'المتغيرات', en: 'Variants'),
  tabPrice(ar: 'السعر', en: 'Price'),
  tabBarcode(ar: 'الباركود', en: 'Barcode'),
  tabQuantity(ar: 'الكمية', en: 'Quantity'),
  identityColumn(ar: 'المتغير', en: 'Variant'),
  colorColumn(ar: 'اللون', en: 'Color'),
  sizeColumn(ar: 'المقاس', en: 'Size'),
  unitColumn(ar: 'الوحدة', en: 'Unit'),
  variantNameColumn(ar: 'اسم المتغير', en: 'Variant name'),
  skuColumn(ar: 'SKU', en: 'SKU'),
  defaultColumn(ar: 'الافتراضي', en: 'Default'),
  activeColumn(ar: 'الحالة', en: 'Status'),
  activeVariant(ar: 'نشط', en: 'Active'),
  inactiveVariant(ar: 'غير نشط', en: 'Inactive'),
  barcodeColumn(ar: 'الباركود', en: 'Barcode'),
  priceSourceColumn(ar: 'مصدر السعر', en: 'Price source'),
  costColumn(ar: 'التكلفة', en: 'Cost'),
  valueUnavailable(ar: 'غير متاح', en: 'Unavailable'),
  notSelected(ar: 'غير محدد', en: 'Not selected'),
  emptyCell(ar: '—', en: '—'),
  noSkipReasons(
    ar: 'لا توجد أسباب تخطٍ إضافية',
    en: 'No additional skip reasons',
  ),
  bulkSkipOperationFailed(
    ar: 'تعذر تنفيذ الإجراء على الصف',
    en: 'The operation could not be completed for this row',
  ),

  draftSaveNotice(
    ar: 'تعديلات المتغيرات والباركود تنتظر زر الحفظ العام أسفل الشاشة.',
    en: 'Variant and barcode edits wait for the main Save button below.',
  ),
  immediateSaveNotice(
    ar: 'تعديلات الأسعار والتكلفة والقواعد تُحفظ فوراً على الخادم.',
    en: 'Price, cost, and rule changes are saved immediately on the server.',
  ),
  tabStatusImmediateSaved(ar: 'محفوظ فورياً', en: 'Saved immediately'),
  tabStatusUnsavedDraft(ar: 'مسودة غير محفوظة', en: 'Unsaved draft'),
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
  showPreview(ar: 'إظهار المعاينة', en: 'Show preview'),
  hidePreview(ar: 'إخفاء المعاينة', en: 'Hide preview'),
  viewCards(ar: 'بطاقات', en: 'Cards'),
  generateVariants(ar: 'فتح مصفوفة التوليد', en: 'Open generation matrix'),
  controlUnavailable(
    ar: 'هذا الإجراء غير متاح في هذا التبويب.',
    en: 'This action is unavailable in this tab.',
  ),
  matrixUnavailable(
    ar: 'لا توجد مصفوفة متاحة حالياً.',
    en: 'No matrix is currently available.',
  ),
  addVariantFailed(
    ar: 'تعذر إضافة المتغير. تحقق من اختيار اللون والمقاس وأن التركيبة غير مكررة.',
    en: 'Could not add the variant. Check the selected color and size and ensure the combination is not duplicated.',
  ),
  primaryActionPrice(
    ar: 'إكمال الأسعار المحددة',
    en: 'Complete selected prices',
  ),
  primaryActionBarcode(
    ar: 'توليد باركود داخلي',
    en: 'Generate internal barcodes',
  ),
  primaryActionQuantity(
    ar: 'عرض الكميات للقراءة فقط',
    en: 'View read-only quantities',
  ),
  primaryActionSummary(ar: 'عرض الملخص', en: 'View summary'),

  filterRecordState(ar: 'الحفظ', en: 'Save state'),
  recordDraft(ar: 'مسودة', en: 'Draft'),
  recordSaved(ar: 'محفوظ', en: 'Saved'),
  filterBrokenRef(ar: 'لون أو مقاس معطوب', en: 'Broken color or size'),
  sortDraftsFirst(ar: 'المسودات أولاً', en: 'Drafts first'),
  bulkGenerateInternal(
    ar: 'توليد باركود داخلي للمحدد',
    en: 'Generate internal barcodes for selected',
  ),
  bulkOperationSummary(
    ar: 'نُفِّذ: {executed}، تُخطّي: {skipped}. الأسباب: {reasons}',
    en: 'Executed: {executed}; skipped: {skipped}. Reasons: {reasons}',
  ),
  bulkSkipProtected(ar: 'متغير محفوظ ومحمي', en: 'Protected saved variant'),
  bulkSkipAlreadyInState(
    ar: 'الحالة مطابقة بالفعل',
    en: 'Already in the requested state',
  ),
  bulkSkipMissingRow(ar: 'لم يعد الصف موجوداً', en: 'Row no longer exists'),
  bulkSkipInvalidKey(ar: 'مفتاح صف غير صالح', en: 'Invalid row key'),
  bulkSkipDraftRequiresSave(
    ar: 'احفظ المنتج أولاً',
    en: 'Save the product first',
  ),
  bulkSkipHasPrimary(
    ar: 'لدى المتغير باركود أساسي بالفعل',
    en: 'Variant already has a primary barcode',
  ),
  bulkDraftSkippedMessage(
    ar: 'تم استثناء {count} مسودة من إجراءات التسعير. احفظ المنتج أولاً.',
    en: '{count} draft rows were skipped by price actions. Save the product first.',
  ),
  confirmBulkBarcodeTitle(
    ar: 'معاينة توليد الباركود',
    en: 'Review barcode generation',
  ),
  confirmBulkBarcodeMessage(
    ar: 'سيُطلب توليد باركود داخلي لـ {count} متغيرات لا تملك باركوداً أساسياً.',
    en: 'An internal barcode will be requested for {count} variants without a primary barcode.',
  ),
  confirmBulkBarcodeImpact(
    ar: 'لن يُستبدل أي باركود أساسي موجود، وستنتظر التغييرات زر الحفظ العام.',
    en: 'Existing primary barcodes will not be replaced. Changes wait for the main Save action.',
  ),
  bulkActivate(ar: 'تفعيل المحدد', en: 'Activate selected'),
  bulkDeactivate(ar: 'إيقاف المحدد', en: 'Deactivate selected'),
  bulkSetColor(ar: 'تعيين اللون للمحدد', en: 'Set color for selected'),
  bulkSetColorTitle(ar: 'تعيين لون المتغيرات', en: 'Set variant color'),
  bulkSetColorDescription(
    ar: 'يُطبّق اللون المختار على الصفوف المحددة القابلة للتعديل فقط.',
    en: 'The selected color is applied only to editable selected rows.',
  ),
  bulkSetSize(ar: 'تعيين المقاس للمحدد', en: 'Set size for selected'),
  bulkSetSizeTitle(ar: 'تعيين مقاس المتغيرات', en: 'Set variant size'),
  bulkSetSizeDescription(
    ar: 'يُطبّق المقاس المختار على الصفوف المحددة القابلة للتعديل فقط.',
    en: 'The selected size is applied only to editable selected rows.',
  ),
  bulkSetUnit(
    ar: 'تعيين وحدة البيع للمحدد',
    en: 'Set selling unit for selected',
  ),
  bulkSetUnitTitle(ar: 'تعيين وحدة البيع', en: 'Set selling unit'),
  bulkSetUnitDescription(
    ar: 'سيتم تطبيق الوحدة المختارة على المتغيرات المحددة التي تسمح بتعديل الوحدة.',
    en: 'The selected unit will be applied to selected variants whose unit can be edited.',
  ),
  bulkRegenerateIdentifiers(
    ar: 'إعادة توليد الاسم وSKU التلقائي',
    en: 'Regenerate automatic name and SKU',
  ),
  confirmBulkRegenerateIdentifiersTitle(
    ar: 'تأكيد إعادة التوليد',
    en: 'Confirm regeneration',
  ),
  confirmBulkRegenerateIdentifiersMessage(
    ar: 'سيُعاد توليد الاسم وSKU للمتغيرات المحددة التي تستخدم قيماً تلقائية فقط ({count}).',
    en: 'Automatic names and SKUs will be regenerated only for selected variants using generated values ({count}).',
  ),
  confirmBulkRegenerateIdentifiersImpact(
    ar: 'لن تتغير القيم اليدوية أو هوية المتغيرات المحفوظة المحمية.',
    en: 'Manual values and protected saved variant identities will not change.',
  ),
  confirmBulkDeactivateTitle(
    ar: 'معاينة إيقاف المتغيرات',
    en: 'Review variant deactivation',
  ),
  confirmBulkDeactivateMessage(
    ar: 'سيتم إيقاف {count} متغيرات. لن تُحذف بياناتها أو سجلها.',
    en: '{count} variants will be deactivated. Their data and history will not be deleted.',
  ),
  confirmBulkDeactivateImpact(
    ar: 'قد تتوقف هذه المتغيرات عن الظهور في عمليات البيع الجديدة.',
    en: 'These variants may no longer appear in new sales.',
  ),
  selectRows(ar: 'تحديد', en: 'Select'),
  finishSelection(ar: 'إنهاء التحديد', en: 'Finish selection'),
  addNewVariant(ar: 'متغير جديد', en: 'New variant'),
  variantDetails(ar: 'تفاصيل المتغير', en: 'Variant details'),
  closeDetails(ar: 'إغلاق التفاصيل', en: 'Close details'),
  unsavedVariantEditsTitle(ar: 'تعديلات غير مطبقة', en: 'Unapplied edits'),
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
  barcodeCountValue(
    ar: 'عدد الباركودات: {count}',
    en: 'Barcode count: {count}',
  ),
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
  summaryDescription(
    ar: 'حالة الأسعار والباركود والتكلفة والمتغيرات الموقوفة.',
    en: 'Overview of prices, barcodes, costs, and inactive variants.',
  ),
  summaryNoPermission(
    ar: 'لا تملك صلاحية عرض ملخص وحدات البيع.',
    en: 'You do not have permission to view the sales units summary.',
  ),
  summaryPricesTitle(
    ar: 'ملخص الأسعار حسب القائمة',
    en: 'Price summary by list',
  ),
  summaryUnified(ar: 'موحّد', en: 'Unified'),
  summaryUnifiedExcept(ar: 'موحّد ما عدا', en: 'Unified except'),
  summaryVaried(ar: 'متفاوت', en: 'Varied'),
  summaryMissing(ar: 'ناقص', en: 'Missing'),
  summaryNoRate(ar: 'بلا سعر صرف', en: 'Missing exchange rate'),
  summaryLoadFailed(
    ar: 'تعذر تحميل بيانات القائمة',
    en: 'Price list data could not be loaded',
  ),
  summaryMissingBarcode(ar: 'بلا باركود أساسي', en: 'Missing primary barcode'),
  summaryMissingCost(ar: 'بلا تكلفة', en: 'Missing cost'),
  summaryBelowCost(ar: 'تحت التكلفة', en: 'Below cost'),
  summaryInactive(ar: 'موقوف', en: 'Inactive'),
  summaryOpen(ar: 'عرض', en: 'View'),
  summaryUnavailable(ar: 'غير متاح', en: 'Unavailable'),
  summaryNoLists(
    ar: 'لا توجد قوائم أسعار فعالة.',
    en: 'No active price lists.',
  ),
  summaryActiveVariants(
    ar: '{count} متغير فعال',
    en: '{count} active variants',
  ),
  summaryInactiveVariants(ar: '{count} موقوف', en: '{count} inactive'),
  summaryColorCount(ar: '{count} ألوان', en: '{count} colors'),
  summarySizes(ar: '{count} مقاسات', en: '{count} sizes'),
  summaryUnit(ar: 'وحدة البيع: {unit}', en: 'Selling unit: {unit}'),
  summaryAttentionTitle(ar: 'يحتاج انتباهك', en: 'Needs your attention'),
  summaryNoIssues(
    ar: 'لا توجد مشكلات تتطلب الانتباه.',
    en: 'No issues need your attention.',
  ),
  summaryNoPrice(ar: 'بلا سعر', en: 'Missing price'),
  summaryNoRateForList(ar: 'بلا سعر صرف', en: 'Missing exchange rate'),
  summaryPriceAlerts(ar: 'تنبيهات الأسعار', en: 'Price alerts'),
  summaryPriceAlertsFor(ar: 'تنبيهات قائمة {list}', en: 'Alerts for {list}'),
  summaryCostTitle(ar: 'التكلفة والهامش', en: 'Cost & margin'),
  summaryAverageCost(ar: 'متوسط التكلفة', en: 'Average cost'),
  summaryLastPurchase(ar: 'آخر تكلفة شراء', en: 'Last purchase cost'),
  summaryMargin(ar: 'الهامش', en: 'Margin'),
  summaryCostCurrencyUnavailable(
    ar: 'بيانات التكلفة أو عملتها غير متاحة؛ أُخفيت المبالغ غير المؤكدة.',
    en: 'Cost data or its currency is unavailable; unverified amounts are hidden.',
  ),
  summaryQuantityTitle(ar: 'الكمية', en: 'Quantity'),
  summaryQuantityTotal(ar: 'الإجمالي', en: 'Total'),
  summaryQuantityMinimum(ar: 'الأقل', en: 'Lowest'),
  summaryQuantityMaximum(ar: 'الأعلى', en: 'Highest'),
  summaryOutOfStock(ar: 'النافد', en: 'Out of stock'),
  summaryRulesTitle(ar: 'قواعد التسعير', en: 'Pricing rules'),
  summaryWinningRule(ar: 'القاعدة الفائزة', en: 'Winning rule'),
  summaryNoWinningRule(ar: 'لا توجد قاعدة فائزة', en: 'No winning rule'),
  summaryAppliedTo(
    ar: 'تنطبق على {count} متغير',
    en: 'Applies to {count} variants',
  ),
  summaryBarcodeTitle(ar: 'الباركود', en: 'Barcodes'),
  summaryPrimaryBarcodeCount(
    ar: '{withBarcode} من {total} متغير محفوظ لها باركود أساسي',
    en: '{withBarcode} of {total} saved variants have a primary barcode',
  ),
  summaryAll(ar: 'الكل', en: 'All'),
  summaryExcept(ar: 'ما عدا', en: 'except'),
  summaryDifferentValues(
    ar: '{count} قيم مختلفة',
    en: '{count} distinct values',
  ),
  summaryOtherGroups(ar: 'و {count} غيرها', en: 'and {count} more'),
  summaryManualSource(ar: 'يدوي', en: 'Manual'),
  summaryRuleSource(ar: 'قاعدة', en: 'Rule'),
  summaryPriceUnavailable(
    ar: 'بيانات الأسعار غير متاحة',
    en: 'Pricing data unavailable',
  ),
  summaryQuantityUnavailable(
    ar: 'بيانات الكمية غير متاحة',
    en: 'Quantity data unavailable',
  ),
  summaryRuleUnavailable(
    ar: 'بيانات القواعد غير متاحة لقائمة الأسعار المختارة',
    en: 'Rule data unavailable for the selected price list',
  ),
  summaryAlertsUnavailable(
    ar: 'تنبيهات قائمة الأسعار المختارة غير متاحة',
    en: 'Alerts for the selected price list are unavailable',
  ),
  summaryNoVariants(
    ar: 'لا توجد متغيرات فعالة.',
    en: 'There are no active variants.',
  ),
  summaryUnitQuantities(
    ar: 'الكميات مفصولة حسب وحدة القياس ولا تُجمع معاً.',
    en: 'Quantities are separated by unit and are not combined.',
  ),
  filterPriceAlerts(ar: 'تنبيهات الأسعار', en: 'Price alerts'),
  summaryAllPriceLists(ar: 'كل قوائم الأسعار', en: 'All price lists'),
  summaryRuleMethodMarkup(ar: 'زيادة على التكلفة', en: 'Markup'),
  summaryRuleMethodMargin(ar: 'هامش ربح', en: 'Margin'),
  summaryDifferentCurrencies(
    ar: 'الأسعار بعملات مختلفة؛ لا يمكن مقارنة حد أدنى وأعلى مباشرة.',
    en: 'Prices use different currencies; a single minimum/maximum range is not comparable.',
  ),
  summaryShowMore(ar: 'عرض المزيد', en: 'Show more'),
  summaryShowLess(ar: 'عرض أقل', en: 'Show less'),
  summaryAttentionUnavailable(
    ar: 'تعذر التحقق من جميع مصادر التنبيهات.',
    en: 'Some attention sources could not be verified.',
  ),
  summaryUnsavedVariants(
    ar: '{count} متغير فعال غير محفوظ؛ لا يدخل في إجماليات الأسعار والتكلفة والمخزون وفحوص التنبيهات.',
    en: '{count} active draft variants are excluded from saved price, cost, stock totals, and attention checks.',
  ),
  filterNotApplied(ar: 'فلتر غير مطبق هنا', en: 'Filter not applied here'),
  summaryUnitUnavailable(
    ar: 'وحدة البيع غير متاحة',
    en: 'Selling unit unavailable',
  );

  const SalesUnitsKeys({required this.ar, required this.en});

  @override
  final String ar;
  @override
  final String en;

  @override
  String get key => 'cat02.salesUnits.$name';
}
