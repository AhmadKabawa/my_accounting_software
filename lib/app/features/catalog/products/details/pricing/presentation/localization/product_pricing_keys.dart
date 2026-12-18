import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductPricingKeys implements AppKey {
  title(ar: 'التسعير', en: 'Pricing'),
  description(
    ar: 'قوائم الأسعار وتكلفة المنتج وأسعار متغيراته.',
    en: 'Price lists, product costs and variant prices.',
  ),
  loading(ar: 'جارٍ تحميل بيانات التسعير…', en: 'Loading pricing data…'),
  loadFailed(
    ar: 'تعذر تحميل بيانات التسعير.',
    en: 'Could not load pricing data.',
  ),
  retry(ar: 'إعادة المحاولة', en: 'Retry'),
  priceList(ar: 'قائمة الأسعار', en: 'Price list'),
  selectedListView(ar: 'القائمة المختارة', en: 'Selected list'),
  allListsView(ar: 'كل القوائم', en: 'All price lists'),
  defaultList(ar: 'الافتراضية', en: 'Default'),
  noLists(ar: 'لا توجد قائمة أسعار فعّالة.', en: 'No active price lists.'),
  allPriceLists(
    ar: 'الأسعار الفعلية حسب قائمة الأسعار',
    en: 'Effective prices by price list',
  ),
  priceListLoadPartial(
    ar: 'تعذر تحميل أسعار بعض القوائم؛ بقيت القوائم الأخرى متاحة.',
    en: 'Some price lists could not be loaded; the remaining lists are available.',
  ),
  listPriceValue(
    ar: '{list}: {amount} {currency} · {source}',
    en: '{list}: {amount} {currency} · {source}',
  ),
  noListPrice(ar: '{list}: بلا سعر', en: '{list}: No price'),
  currency(ar: 'العملة', en: 'Currency'),
  effectiveCurrency(ar: 'عملة السعر', en: 'Price currency'),
  validFrom(ar: 'ساري من', en: 'Valid from'),
  validTo(ar: 'ساري حتى', en: 'Valid until'),
  hasFuturePrice(ar: 'سعر مستقبلي', en: 'Future price'),
  noFuturePrice(ar: 'لا يوجد', en: 'None'),
  baseCurrency(ar: 'العملة الأساسية', en: 'Base currency'),
  fixedNonBaseWarning(
    ar: 'سعر ثابت بعملة غير أساسية: يتغير هامش ربحه مع سعر الصرف',
    en: 'Fixed price in a non-base currency: its profit margin changes with the exchange rate.',
  ),
  fixedNonBaseBadge(
    ar: 'ثابت بعملة غير أساسية',
    en: 'Fixed in non-base currency',
  ),
  originalPriceLabel(ar: 'السعر الأصلي', en: 'Original price'),
  originalPriceValue(
    ar: 'المبلغ الأصلي: {amount} {currency}',
    en: 'Original amount: {amount} {currency}',
  ),
  pricingDetailUnavailable(
    ar: 'تعذر تحميل تفاصيل العملة الأصلية لبعض الأسعار؛ الأسعار الفعلية ما زالت متاحة.',
    en: 'Original-currency details could not be loaded for some prices; effective prices remain available.',
  ),
  showBaseCurrency(
    ar: 'عرض سعر القائمة المحددة بالعملة الأساسية',
    en: 'Show selected list in base currency',
  ),
  showListCurrency(
    ar: 'عرض سعر القائمة بعملتها',
    en: 'Show selected list currency',
  ),
  baseCurrencyReadOnly(
    ar: 'العرض بالعملة الأساسية تقريبي؛ يبقى السعر اليدوي محفوظاً بعملته الأصلية.',
    en: 'Base-currency display is approximate; manual prices remain stored in their original currency.',
  ),
  approximatePrice(ar: '≈ {amount}', en: '≈ {amount}'),
  exchangeRate(
    ar: 'سعر الصرف المعتمد: 1 {from} = {rate} {to}',
    en: 'Approved exchange rate: 1 {from} = {rate} {to}',
  ),
  variants(ar: 'متغيرات المنتج', en: 'Product variants'),
  pricingScope(ar: 'نطاق التسعير', en: 'Pricing scope'),
  pricesTab(ar: 'الأسعار', en: 'Prices'),
  rulesTab(ar: 'القواعد', en: 'Rules'),
  costsTab(ar: 'التكلفة', en: 'Costs'),
  noVariants(
    ar: 'لا توجد متغيرات لهذا المنتج بعد.',
    en: 'This product has no variants yet.',
  ),
  goVariants(ar: 'الانتقال إلى تبويب المتغيرات', en: 'Go to variants tab'),
  unsavedProduct(
    ar: 'احفظ المنتج أولاً لإدارة أسعاره.',
    en: 'Save the product first to manage its prices.',
  ),
  saveProductNow(ar: 'حفظ المنتج الآن', en: 'Save product now'),
  draftUnsavedIndicator(ar: 'مسودة غير محفوظة', en: 'Unsaved draft'),
  immediateSavedIndicator(
    ar: 'السعر محفوظ فورياً',
    en: 'Price saved immediately',
  ),
  noPermission(
    ar: 'لا تملك صلاحية إدارة الأسعار؛ يمكنك الاطلاع فقط.',
    en: 'You can view prices but cannot manage them.',
  ),
  noCostPermission(
    ar: 'لا تملك صلاحية عرض التكلفة.',
    en: 'You do not have permission to view costs.',
  ),
  missingPrice(ar: 'بلا سعر', en: 'No price'),
  notAvailable(ar: 'غير متاح', en: 'Not available'),
  missingRate(ar: 'بلا سعر صرف', en: 'No exchange rate'),
  manual(ar: 'يدوي', en: 'Manual'),
  rule(ar: 'قاعدة', en: 'Rule'),
  ruleName(ar: 'قاعدة: {name}', en: 'Rule: {name}'),
  scheduled(ar: 'سعر مجدول', en: 'Scheduled price'),
  price(ar: 'السعر الفعلي', en: 'Effective price'),
  priceListOption(ar: '{name} · {currency}', en: '{name} · {currency}'),
  variantIdentity(
    ar: '{color} · {size} · {sku}',
    en: '{color} · {size} · {sku}',
  ),
  priceValue(ar: 'السعر: {amount}', en: 'Price: {amount}'),
  sourceValue(ar: 'المصدر: {source}', en: 'Source: {source}'),
  ruleWinnerValue(ar: 'القاعدة الفائزة: {rule}', en: 'Winning rule: {rule}'),
  averageCostValue(ar: 'متوسط التكلفة: {amount}', en: 'Average cost: {amount}'),
  lastPurchaseCostValue(
    ar: 'آخر سعر شراء: {amount}',
    en: 'Last purchase cost: {amount}',
  ),
  marginValue(ar: 'هامش الربح: {margin}%', en: 'Profit margin: {margin}%'),

  source(ar: 'المصدر', en: 'Source'),
  margin(ar: 'هامش الربح', en: 'Profit margin'),
  marginUnavailable(ar: '\u2014', en: '\u2014'),
  select(ar: 'تحديد', en: 'Select'),
  deselect(ar: 'إلغاء التحديد', en: 'Deselect'),
  selectedCount(ar: 'المحدد: {count}', en: 'Selected: {count}'),
  setModelPrice(ar: 'سعر الموديل', en: 'Model price'),
  setSelectedPrice(ar: 'تسعير المحدد', en: 'Price selected'),
  percentageChange(ar: 'تغيير بنسبة', en: 'Change by percentage'),
  copyFromList(ar: 'نسخ من قائمة', en: 'Copy from price list'),
  sourcePriceList(ar: 'قائمة المصدر', en: 'Source price list'),
  targetPriceList(ar: 'القائمة المستهدفة', en: 'Target price list'),
  percentagePrompt(
    ar: 'أدخل نسبة التغيير (مثلاً 10 أو -5)',
    en: 'Enter change percentage (e.g. 10 or -5)',
  ),
  selectPriceListPrompt(
    ar: 'اختر قائمة الأسعار المستهدفة',
    en: 'Choose the target price list',
  ),
  clearAutomatic(ar: 'الرجوع للتلقائي', en: 'Return to automatic'),
  copyModelPrice(ar: 'نسخ سعر الموديل', en: 'Copy model price'),
  enterPrice(ar: 'أدخل السعر', en: 'Enter price'),
  amount(ar: 'المبلغ', en: 'Amount'),
  confirm(ar: 'تأكيد', en: 'Confirm'),
  cancel(ar: 'إلغاء', en: 'Cancel'),
  saveSuccess(
    ar: 'تم تحديث الأسعار بنجاح.',
    en: 'Prices updated successfully.',
  ),
  saveSuccessWithList(
    ar: 'تم تحديث {count} سعراً في قائمة {list}.',
    en: 'Updated {count} prices in {list}.',
  ),
  clearSuccessWithList(
    ar: 'تم إرجاع {count} سعراً إلى القاعدة في قائمة {list}.',
    en: 'Restored {count} prices to rule pricing in {list}.',
  ),
  clearAutomaticImpact(
    ar: 'سيتم إرجاع {count} متغيراً إلى التسعير بالقواعد في قائمة {list}.',
    en: '{count} variants will return to rule-based pricing in {list}.',
  ),
  bulkPercentageImpact(
    ar: 'سيتم تغيير أسعار {count} متغيراً بنسبة {percentage}% في قائمة {list}.',
    en: 'Prices for {count} variants will change by {percentage}% in {list}.',
  ),
  bulkCopyImpact(
    ar: 'سيتم نسخ أسعار {count} متغيراً من {source} إلى {target}.',
    en: 'Prices for {count} variants will be copied from {source} to {target}.',
  ),
  clearSuccess(
    ar: 'تم الرجوع إلى التسعير التلقائي.',
    en: 'Automatic pricing restored.',
  ),
  belowCost(
    ar: 'السعر أقل من التكلفة؛ هل تريد المتابعة؟',
    en: 'The price is below cost. Continue?',
  ),
  scheduledWarning(
    ar: 'سيؤدي هذا الإجراء إلى حذف الأسعار المجدولة للمتغيرات المتأثرة.',
    en: 'This action will delete scheduled prices for the affected variants.',
  ),
  roundedPreview(
    ar: 'السعر بعد التقريب: {amount}',
    en: 'Rounded effective price: {amount}',
  ),
  priceEditImpact(
    ar: 'سيتم تحديث {count} متغيراً في قائمة {list}. سيتم استبدال السعر اليدوي في {manual} متغيرات، وحذف {scheduled} أسعار مجدولة.',
    en: '{count} variants will be updated in {list}. Manual prices will be replaced for {manual} variants, and {scheduled} scheduled prices will be deleted.',
  ),
  priceMatrix(ar: 'مصفوفة اللون والمقاس', en: 'Color and size matrix'),
  saveMatrixPrices(ar: 'حفظ أسعار المصفوفة', en: 'Save matrix prices'),
  matrixDisabled(
    ar: 'المصفوفة متوقفة وفق قرار CAT-02 D1؛ استخدم أعمدة قوائم الأسعار.',
    en: 'The matrix is disabled by CAT-02 D1; use the price-list columns instead.',
  ),
  matrixImpact(
    ar: 'سيتم تحديث {count} متغيراً، واستبدال {manual} أسعار يدوية، وحذف {scheduled} أسعار مجدولة.',
    en: '{count} variants will be updated, {manual} manual prices replaced, and {scheduled} scheduled prices deleted.',
  ),
  matrixEmpty(
    ar: 'لا توجد تركيبات لون ومقاس لعرضها في المصفوفة.',
    en: 'There are no color and size combinations to display in the matrix.',
  ),
  reason(ar: 'سبب التعديل', en: 'Reason'),
  cost(ar: 'التكلفة', en: 'Cost'),
  averageCost(ar: 'متوسط التكلفة', en: 'Average cost'),
  lastPurchaseCost(ar: 'آخر سعر شراء', en: 'Last purchase cost'),
  noBaseCurrency(
    ar: 'تعذر تحديد العملة الأساسية؛ تم تعطيل تعديل التكلفة لحماية التقييم المحاسبي.',
    en: 'The base currency could not be determined. Cost editing is disabled to protect accounting valuation.',
  ),
  editCost(ar: 'تصحيح التكلفة المحاسبية', en: 'Correct accounting cost'),
  costCorrectionTitle(
    ar: 'تصحيح التكلفة المحاسبية',
    en: 'Accounting cost correction',
  ),
  costCorrectionWarning(
    ar: 'هذا الإجراء يستبدل متوسط التكلفة وآخر سعر شراء المسجلين للمتغير. وقد ينشئ قيد إعادة تقييم للمخزون. لا يُستخدم لتحديث سعر السوق أو سعر البيع.',
    en: 'This replaces the variant’s recorded average cost and last purchase cost. It may create an inventory revaluation entry. It is not a market-price or selling-price update.',
  ),
  saveCost(ar: 'حفظ التكلفة', en: 'Save cost'),
  modelCost(ar: 'تكلفة الموديل', en: 'Model cost'),
  variantCost(ar: 'تكلفة المتغير', en: 'Variant cost'),
  costSaved(ar: 'تم تحديث التكلفة بنجاح.', en: 'Cost updated successfully.'),
  reasonRequired(
    ar: 'سبب تعديل التكلفة مطلوب.',
    en: 'A reason is required for cost changes.',
  ),
  amountRequired(
    ar: 'أدخل مبلغاً أكبر من صفر.',
    en: 'Enter an amount greater than zero.',
  ),
  costPreview(
    ar: 'سيؤثر التعديل على مخزون مقداره {quantity}، وفارق التقييم {delta}.',
    en: 'This affects stock quantity {quantity}; valuation difference: {delta}.',
  ),
  rules(ar: 'قواعد التسعير الفعالة', en: 'Active pricing rules'),
  newProductRule(
    ar: 'قاعدة جديدة لهذا المنتج',
    en: 'New rule for this product',
  ),
  reviewPricingReminder(
    ar: 'توجد متغيرات بلا سعر أو تكلفة؛ راجع تبويب التسعير. هذه ملاحظة لا تمنع النشر.',
    en: 'Some variants have no price or cost. Review the pricing tab. This reminder does not block publishing.',
  ),
  ruleIsWinner(
    ar: 'القاعدة الجديدة هي القاعدة الفائزة للمتغيرات التي تنطبق عليها.',
    en: 'The new rule is the winning rule for the variants it applies to.',
  ),
  ruleWasOverridden(
    ar: 'لم تفز القاعدة الجديدة؛ توجد قاعدة أعلى أولوية أو أكثر تخصيصاً: {rule}.',
    en: 'The new rule did not win; a higher-priority or more specific rule applies: {rule}.',
  ),
  ruleWinner(ar: 'القاعدة الفائزة', en: 'Winning rule'),
  emptyRules(
    ar: 'لا توجد قاعدة فعالة فائزة حالياً لأي متغير في هذا المنتج.',
    en: 'No active rule is currently winning for this product’s variants.',
  ),
  missingRateWarning(
    ar: 'لا يوجد سعر صرف معتمد لهذه القائمة؛ لن يظهر سعر فعلي حتى توفر سعر الصرف.',
    en: 'No approved exchange rate exists for this list; effective prices remain unavailable until a rate is provided.',
  ),
  summaryMissingPrice(
    ar: 'متغيرات بلا سعر: {count}',
    en: 'Variants without price: {count}',
  ),
  summaryMissingCost(
    ar: 'متغيرات بلا تكلفة: {count}',
    en: 'Variants without cost: {count}',
  ),
  summaryBelowCost(ar: 'أقل من التكلفة: {count}', en: 'Below cost: {count}'),
  rulePrice(ar: 'السعر حسب القاعدة', en: 'Rule-based price'),
  rulePriceValue(
    ar: 'السعر حسب القاعدة: {amount}',
    en: 'Rule-based price: {amount}',
  ),
  rulePriceEquation(
    ar: '{cost} {operator} {factor}',
    en: '{cost} {operator} {factor}',
  ),
  rulePriceNoRule(ar: 'لا توجد قاعدة منطبقة', en: 'No applicable rule'),
  rulePriceNoCost(
    ar: 'القاعدة منطبقة لكن لا توجد تكلفة',
    en: 'Rule applies but cost is unavailable',
  ),
  rulePriceNoRate(
    ar: 'لا يوجد سعر صرف لهذه القائمة',
    en: 'No exchange rate for this price list',
  ),
  rulePriceUnknown(
    ar: 'حالة تسعير القاعدة غير معروفة؛ أعد تحميل البيانات.',
    en: 'Unknown rule-pricing state; reload the data.',
  ),
  directTargetAdd(ar: 'إضافة استهداف مباشر', en: 'Add direct target'),
  directTargetRemove(ar: 'إزالة الاستهداف المباشر', en: 'Remove direct target'),
  directTargetConfirm(
    ar: 'إزالة استهداف هذا المنتج من القاعدة؟',
    en: 'Remove this product target from the rule?',
  ),
  directTargetSystemBlocked(
    ar: 'قواعد النظام للعرض فقط ولا يمكن تعديل أهدافها.',
    en: 'System rules are read-only and their targets cannot be changed.',
  ),
  ruleAssignmentsUnavailable(
    ar: 'تعذر تحميل تعيينات القواعد؛ أعد المحاولة قبل تعديل الاستهداف.',
    en: 'Rule assignments are unavailable; retry before changing targets.',
  ),
  directTargetLastBlocked(
    ar: 'لا يمكن إزالة آخر هدف من القاعدة.',
    en: 'The last target cannot be removed.',
  ),
  ruleDataUnavailable(
    ar: 'تعذر تحميل بيانات القواعد؛ بقية بيانات التسعير متاحة.',
    en: 'Rule details could not be loaded; the rest of pricing data is available.',
  ),

  alertBelowCost(ar: 'السعر أقل من التكلفة', en: 'Below cost'),
  alertBelowMargin(ar: 'الهامش أقل من الحد الأدنى', en: 'Below minimum margin'),
  alertRuleDifference(
    ar: 'السعر اليدوي يختلف عن القاعدة',
    en: 'Manual price differs from rule',
  ),
  alertCheckSkipped(
    ar: 'تعذر إكمال فحص التنبيه',
    en: 'Alert check could not be completed',
  ),
  alertsUnavailable(
    ar: 'تعذر تحميل تنبيهات الأسعار؛ بقية بيانات التسعير متاحة.',
    en: 'Price alerts are unavailable; other pricing data remains available.',
  ),
  alertsPanelTitle(ar: 'تنبيهات الأسعار', en: 'Price alerts'),
  noPriceAlerts(
    ar: 'لا توجد تنبيهات أسعار حالياً.',
    en: 'There are no price alerts right now.',
  ),

  directProductTarget(ar: 'استهداف مباشر للمنتج', en: 'Direct product target'),
  ruleMatchedVia(ar: 'ينطبق عبر: {targets}', en: 'Matched via: {targets}'),
  ruleApplicableLists(
    ar: 'قوائم مرتبطة: {lists}',
    en: 'Configured price lists: {lists}',
  ),
  ruleWinningLists(
    ar: 'القوائم التي تفوز فيها: {lists}',
    en: 'Winning price lists: {lists}',
  ),
  applicableRules(ar: 'القواعد المنطبقة', en: 'Applicable rules'),
  ruleScope(ar: 'النطاق: {scope}', en: 'Scope: {scope}'),
  ruleMethod(ar: 'الطريقة: {method}', en: 'Method: {method}'),
  rulePercentage(ar: 'النسبة: {percentage}', en: 'Percentage: {percentage}'),
  rulePriority(ar: 'الأولوية: {priority}', en: 'Priority: {priority}'),
  ruleWinnerBadge(ar: 'الفائزة', en: 'Winner'),
  scopeProduct(ar: 'منتج', en: 'Product'),
  scopeCategory(ar: 'تصنيف', en: 'Category'),
  scopeTag(ar: 'وسم', en: 'Tag'),
  scopeBrand(ar: 'ماركة', en: 'Brand'),
  scopeProductType(ar: 'نوع المنتج', en: 'Product type'),
  scopeGlobal(ar: 'عامة', en: 'Global'),
  methodMarkup(ar: 'زيادة على التكلفة', en: 'Markup'),
  methodMargin(ar: 'هامش ربح', en: 'Margin'),
  manualAbove(ar: 'يدوي أعلى', en: 'Manual higher'),
  manualBelow(ar: 'يدوي أقل', en: 'Manual lower'),
  manualMatches(ar: 'يدوي مطابق', en: 'Manual matches'),
  manualOverridesRule(
    ar: 'السعر اليدوي يعطّل القاعدة',
    en: 'Manual price overrides the rule',
  ),
  ruleDifference(ar: 'الفرق: {difference}', en: 'Difference: {difference}'),
  costPreviewTitle(
    ar: 'تأكيد أثر تعديل التكلفة',
    en: 'Confirm cost change impact',
  ),
  noVariantsDescription(
    ar: 'أضف الألوان والمقاسات من تبويب المتغيرات أولاً.',
    en: 'Add colors and sizes from the Variants tab first.',
  ),
  ruleCostBasisValue(ar: 'أساس التكلفة: {basis}', en: 'Cost basis: {basis}'),
  baseCostValue(ar: 'التكلفة الأساسية: {amount}', en: 'Base cost: {amount}'),
  costBasisLastPurchase(ar: 'آخر شراء', en: 'Last purchase'),
  costBasisAverage(ar: 'المتوسط', en: 'Average'),
  equationMarkup(
    ar: 'التكلفة × (1 + {percentage})',
    en: 'Cost × (1 + {percentage})',
  ),
  equationMargin(
    ar: 'التكلفة ÷ (1 − {percentage})',
    en: 'Cost ÷ (1 − {percentage})',
  ),
  missingPriceTitle(ar: 'بلا سعر', en: 'No price'),
  filterMissingPrice(
    ar: 'عرض المتغيرات بلا سعر',
    en: 'Show variants without a price',
  ),
  clearMissingPriceFilter(ar: 'عرض جميع المتغيرات', en: 'Show all variants'),
  noMissingPriceVariants(
    ar: 'لا توجد متغيرات بلا سعر.',
    en: 'No variants without a price.',
  ),
  missingCostTitle(ar: 'بلا تكلفة', en: 'No cost'),
  belowCostTitle(ar: 'أقل من التكلفة', en: 'Below cost'),
  ruleDetails(ar: 'تفاصيل القاعدة', en: 'Rule details'),
  marketCost(ar: 'تكلفة السوق', en: 'Market cost'),
  marketCostUnavailable(
    ar: 'تكلفة السوق غير متاحة بعد؛ بقية بيانات التسعير تعمل بشكل طبيعي.',
    en: 'Market cost is not available yet; the rest of pricing remains available.',
  ),
  marketCostDescription(
    ar: 'تكلفة مستقلة لا تغيّر التكلفة المحاسبية ولا تنشئ قيداً.',
    en: 'A separate observation that does not change accounting cost or create a journal entry.',
  ),
  addMarketCost(ar: 'إضافة تكلفة سوق', en: 'Add market cost'),
  marketCostAll(ar: 'كل المتغيرات', en: 'All variants'),
  marketCostSelected(ar: 'المتغيرات المحددة', en: 'Selected variants'),
  marketCostColor(ar: 'اللون: {name}', en: 'Color: {name}'),
  marketCostSize(ar: 'المقاس: {name}', en: 'Size: {name}'),
  marketCostAmount(ar: 'مبلغ تكلفة السوق', en: 'Market cost amount'),
  marketCostCurrency(ar: 'عملة الإدخال', en: 'Input currency'),
  marketCostReason(ar: 'سبب تكلفة السوق', en: 'Market cost reason'),
  marketCostPreviewTitle(
    ar: 'معاينة أثر تكلفة السوق',
    en: 'Preview market cost impact',
  ),
  marketCostPreviewImpact(
    ar: 'سيُضاف سجل لـ {count} متغيراً. الأسعار اليدوية لا تتغير، وقواعد المتوسط لا تتأثر. المعاينة التقديرية لأسعار القواعد:\n{impact}',
    en: 'A market-cost record will be added for {count} variants. Manual prices remain unchanged and average rules are unaffected. Estimated rule-price impact:\n{impact}',
  ),
  marketCostPreviewUnavailable(
    ar: 'لا يمكن حساب معاينة رقمية لهذا المتغير بسبب نقص بيانات القاعدة أو سعر الصرف.',
    en: 'A numeric preview is unavailable for this variant because rule or exchange-rate data is missing.',
  ),
  marketCostNoRule(
    ar: 'لا توجد قاعدة تسعير منطبقة على هذا المتغير.',
    en: 'No pricing rule applies to this variant.',
  ),
  marketCostManualUnchanged(
    ar: 'السعر اليدوي — لن يتغير',
    en: 'Manual price — unchanged',
  ),
  marketCostAverageUnchanged(
    ar: 'قاعدة المتوسط — لن تتغير',
    en: 'Average-cost rule — unchanged',
  ),
  marketCostPreview(
    ar: 'سيُضاف سجل لـ {count} متغيراً. الأسعار اليدوية لن تتغير، وقواعد المتوسط لا تتأثر؛ قواعد آخر شراء ستعيد التقييم بعد الحفظ.',
    en: 'A market-cost record will be added for {count} variants. Manual prices remain unchanged and average rules are unaffected; last-purchase rules will recalculate after saving.',
  ),
  marketCostSaved(
    ar: 'تمت إضافة تكلفة السوق دون تعديل التكلفة المحاسبية.',
    en: 'Market cost was added without changing accounting cost.',
  ),
  marketCostHistory(ar: 'سجل تكلفة السوق', en: 'Market cost history'),
  closeHistory(ar: 'إغلاق السجل', en: 'Close history'),
  marketCostNoHistory(
    ar: 'لا يوجد سجل تكلفة سوق لهذا المتغير.',
    en: 'No market-cost history for this variant.',
  ),
  marketCostCurrent(
    ar: 'تكلفة السوق الحالية: {amount} · {date}',
    en: 'Current market cost: {amount} · {date}',
  ),
  marketCostBase(
    ar: 'بالعملة الأساسية: {amount}',
    en: 'Base currency: {amount}',
  ),
  marketCostBasis(
    ar: 'أساس القاعدة: {basis}. تُستخدم تكلفة السوق فقط إذا كانت أحدث من آخر شراء.',
    en: 'Rule basis: {basis}. Market cost is used only when newer than the last purchase.',
  ),
  marketCostNoRate(
    ar: 'بعض العملات لا تملك سعر صرف معتمداً؛ لن تظهر ضمن عملات إدخال تكلفة السوق.',
    en: 'Some currencies have no approved exchange rate and are unavailable for market-cost entry.',
  ),
  priceCards(ar: 'طباعة كروت التسعير', en: 'Print price cards'),
  priceCardsTitle(ar: 'إعداد كروت التسعير', en: 'Price card settings'),
  priceCardsSelection(ar: 'المتغيرات', en: 'Variants'),
  priceCardsAll(ar: 'الكل', en: 'All'),
  priceCardsColor(ar: 'حسب اللون', en: 'By color'),
  priceCardsSize(ar: 'حسب المقاس', en: 'By size'),
  priceCardsManual(ar: 'تحديد يدوي', en: 'Manual selection'),
  priceCardsScan(ar: 'بالمسح', en: 'Scan'),
  priceCardsCopies(ar: 'عدد النسخ لكل متغير', en: 'Copies per variant'),
  priceCardsSecondPrice(
    ar: 'إظهار سعر من قائمة ثانية',
    en: 'Include a second price list',
  ),
  priceCardsLayout(ar: 'تخطيط الطباعة', en: 'Print layout'),
  priceCardsRoll(ar: 'رول مستمر', en: 'Continuous roll'),
  priceCardsThermal(ar: 'كرت لكل صفحة حرارية', en: 'One card per thermal page'),
  priceCardsA4(ar: 'شبكة ورقة A4', en: 'A4 grid'),
  priceCardsPreview(ar: 'إجمالي الكروت', en: 'Total cards'),
  priceCardsExcluded(ar: 'متغيرات مستبعدة', en: 'Excluded variants'),
  priceCardsMissingBarcode(
    ar: 'بعض المتغيرات بلا باركود أساسي؛ ستطبع دون باركود.',
    en: 'Some variants have no primary barcode; they will print without one.',
  ),
  priceCardsMissingPrice(
    ar: 'لا يوجد سعر فعلي في القائمة المحددة.',
    en: 'No effective price in the selected list.',
  ),
  priceCardsMissingRate(
    ar: 'لا يوجد سعر صرف معتمد أو سعر فعلي لهذه القائمة.',
    en: 'No approved exchange rate or effective price for this list.',
  ),
  priceCardsDispatched(
    ar: 'تم إرسال الكروت إلى نافذة الطباعة.',
    en: 'Price cards were sent to the print dialog.',
  ),
  priceCardsFailed(
    ar: 'تعذرت طباعة كروت التسعير.',
    en: 'Could not print price cards.',
  ),
  priceCardsUnsupported(
    ar: 'الطباعة غير مدعومة بعد على هذه المنصة.',
    en: 'Printing is not supported on this platform yet.',
  ),
  priceCardsCardSize(ar: 'مقاس الكرت', en: 'Card size'),
  priceCardsInvalidCopies(
    ar: 'أدخل عدد نسخ بين 1 و50.',
    en: 'Enter copies from 1 to 50.',
  ),
  priceCardsBarcodeLoading(ar: 'جارٍ تحميل الباركود…', en: 'Loading barcodes…'),
  priceCardsBarcodeLoadFailed(
    ar: 'تعذر تحميل بيانات الباركود. أعد المحاولة قبل الطباعة.',
    en: 'Could not load barcode data. Retry before printing.',
  ),
  priceCardsNameLoadFailed(
    ar: 'تعذر تحميل اسم المنتج. أعد المحاولة قبل الطباعة.',
    en: 'Could not load the product name. Retry before printing.',
  ),
  priceCardsUnknownBarcode(
    ar: 'الرمز الممسوح غير معروف لهذا المنتج.',
    en: 'The scanned code is not recognized for this product.',
  ),
  priceCardsDataRequired(
    ar: 'يجب تحميل اسم المنتج والباركود بنجاح قبل الطباعة.',
    en: 'The product name and barcodes must load successfully before printing.',
  ),
  priceCardsRetry(ar: 'إعادة المحاولة', en: 'Retry'),
  overview(
    ar: 'أسعار المتغيرات في كل القوائم',
    en: 'Variant prices across all lists',
  ),
  newPricing(ar: 'تسعير جديد', en: 'New pricing'),
  filterAll(ar: 'الكل', en: 'All'),
  searchVariants(
    ar: 'بحث باللون أو المقاس أو الرمز',
    en: 'Search by color, size or SKU',
  ),
  listTools(
    ar: 'تعديل تفصيلي لقائمة وقواعدها',
    en: 'Edit one list and its rules',
  ),
  composerImpact(
    ar: 'سيُسعَّر {count} متغير، منها {manual} لها سعر يدوي حالياً.',
    en: '{count} variants will be priced; {manual} already have a manual price.',
  ),
  viewData(ar: 'البيانات', en: 'Data'),
  viewBarcode(ar: 'الباركود', en: 'Barcode'),
  viewQuantity(ar: 'الكمية', en: 'Quantity'),
  status(ar: 'الحالة', en: 'Status'),
  active(ar: 'فعّال', en: 'Active'),
  inactive(ar: 'متوقف', en: 'Inactive'),
  noBarcode(ar: 'بلا باركود', en: 'No barcode'),
  refresh(ar: 'تحديث', en: 'Refresh'),
  activate(ar: 'تفعيل المحدد', en: 'Activate selected'),
  deactivate(ar: 'إيقاف المحدد', en: 'Deactivate selected'),
  internalBarcode(
    ar: 'توليد باركود داخلي للمحدد',
    en: 'Internal barcode for selected',
  ),
  pendingSave(
    ar: 'أضيفت التغييرات للمسودة، احفظها من الشريط السفلي.',
    en: 'Changes added to the draft. Save them from the bottom bar.',
  ),
  openEditor(ar: 'إضافة أو تعديل المتغيرات', en: 'Add or edit variants'),
  closeEditor(ar: 'إخفاء محرر المتغيرات', en: 'Hide variant editor'),
  marketCostRange(ar: 'نطاق إضافة تكلفة السوق', en: 'Market-cost range'),
  marketCostScopeAll(ar: 'كل المتغيرات', en: 'All variants'),
  marketCostScopeSelected(ar: 'المتغيرات المحددة', en: 'Selected variants'),
  marketCostScopeColor(ar: 'حسب اللون', en: 'By color'),
  marketCostScopeSize(ar: 'حسب المقاس', en: 'By size'),
  marketCostVariant(ar: 'المتغير', en: 'Variant'),
  marketCostLastPurchase(ar: 'آخر شراء', en: 'Last purchase'),
  marketCostAverage(ar: 'المتوسط', en: 'Average'),
  marketCostDate(ar: 'التاريخ', en: 'Date'),
  marketCostFx(ar: 'سعر الصرف', en: 'Exchange rate'),
  marketCostHistoryLabel(ar: 'السجل', en: 'History'),
  marketCostEstimated(ar: 'تقديرية', en: 'Estimated'),
  marketCostPreviewEstimated(
    ar: 'هذه معاينة تقديرية محسوبة في الواجهة؛ قد تختلف القيم النهائية بعد الحفظ.',
    en: 'This is an estimated client-side preview; final values may differ after saving.',
  ),
  marketCostImpactSummary(
    ar: 'عدد المتغيرات: {count} · يدوي لا يتغير: {manual} · متوسط لا يتغير: {average} · إعادة تقييم تقديرية: {projected} · غير متاح: {unavailable}',
    en: 'Variants: {count} · Manual unchanged: {manual} · Average unchanged: {average} · Estimated repricing: {projected} · Unavailable: {unavailable}',
  ),
  marketCostImpactRows(
    ar: 'تفاصيل المتغيرات المتأثرة',
    en: 'Affected variants',
  ),
  marketCostNoRows(
    ar: 'لا توجد متغيرات ضمن النطاق المحدد.',
    en: 'No variants in the selected scope.',
  ),
  priceCardsNoEligibleVariants(
    ar: 'اختر متغيراً واحداً على الأقل له سعر فعلي؛ الحد الإجمالي 500 كرت.',
    en: 'Select at least one priced variant; total cards cannot exceed 500.',
  );

  const ProductPricingKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.pricing.$name';
}
