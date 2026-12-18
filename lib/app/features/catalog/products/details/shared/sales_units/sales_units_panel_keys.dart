import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum SalesUnitsPanelKeys implements AppKey {
  percentageChange(ar: 'تغيير بنسبة', en: 'Change by percentage'),
  copyFromList(ar: 'نسخ من قائمة', en: 'Copy from price list'),
  clearAutomatic(ar: 'الرجوع للتلقائي', en: 'Return to automatic'),
  marketCost(ar: 'تكلفة السوق', en: 'Market cost'),
  copyModelPrice(ar: 'نسخ سعر الموديل', en: 'Copy model price'),
  accountingCost(ar: 'تصحيح التكلفة المحاسبية', en: 'Correct accounting cost'),
  priceCards(ar: 'طباعة كروت التسعير', en: 'Print price cards'),
  marketCostHistory(ar: 'سجل تكلفة السوق', en: 'Market cost history'),
  printLabels(ar: 'طباعة الملصقات', en: 'Print labels'),
  back(ar: 'رجوع', en: 'Back'),
  unsavedPanelCloseTitle(ar: 'تغييرات غير محفوظة', en: 'Unsaved changes'),
  unsavedPanelCloseMessage(
    ar: 'توجد تغييرات متغيرات لم تُحفظ بعد. إغلاق اللوحة سيُبقيها كمسودة لتتمكن من حفظها من زر الحفظ العام.',
    en: 'Variant changes are still unsaved. Closing this panel will keep them as a draft for the main Save action.',
  ),
  closePanelKeepDraft(
    ar: 'إغلاق اللوحة مع إبقاء المسودة',
    en: 'Close panel and keep draft',
  ),
  shortcutVisible(ar: 'الظاهر', en: 'Visible'),
  shortcutMissing(ar: 'الناقص', en: 'Missing'),
  lastActiveRuleTarget(
    ar: 'لا يمكن إزالة آخر استهداف لقاعدة فعّالة. عطّل القاعدة من شاشة قواعد التسعير.',
    en: 'The last target of an active rule cannot be removed. Disable the rule from the Pricing Rules screen.',
  ),
  copyPriceImpact(
    ar: 'سيتم نسخ أسعار {count} متغيراً من {source} إلى {target}.',
    en: 'Prices for {count} variants will be copied from {source} to {target}.',
  ),
  choosePriceList(
    ar: 'اختر قائمة الأسعار المستهدفة',
    en: 'Choose a target price list',
  ),
  selectionActions(ar: 'إجراءات', en: 'Actions'),
  impactCount(
    ar: 'عدد الوحدات المستهدفة: {count}',
    en: 'Target units: {count}',
  ),
  excludedCount(
    ar: 'الوحدات المستبعدة: {count}',
    en: 'Excluded units: {count}',
  ),
  selectedCount(ar: '{count} محدد', en: '{count} selected'),
  singleTargetRequired(
    ar: 'اختر متغيراً واحداً لهذا الإجراء.',
    en: 'Select exactly one variant for this action.',
  ),
  statusChangeImpact(
    ar: 'سيتم تغيير حالة {count} متغيراً إلى {status}.',
    en: 'The status of {count} variants will change to {status}.',
  );

  const SalesUnitsPanelKeys({required this.ar, required this.en});

  @override
  final String ar;

  @override
  final String en;

  @override
  String get key => 'cat02.salesUnitsPanel.$name';
}
