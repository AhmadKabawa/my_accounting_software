import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum SalesUnitsPanelKeys implements AppKey {
  back(ar: 'رجوع', en: 'Back'),
  shortcutVisible(ar: 'الظاهر', en: 'Visible'),
  shortcutMissing(ar: 'الناقص', en: 'Missing'),
  lastActiveRuleTarget(ar: 'لا يمكن إزالة آخر استهداف لقاعدة فعّالة. عطّل القاعدة من شاشة قواعد التسعير.', en: 'The last target of an active rule cannot be removed. Disable the rule from the Pricing Rules screen.'),
  copyPriceImpact(ar: 'سيتم نسخ أسعار {count} متغيراً من {source} إلى {target}.', en: 'Prices for {count} variants will be copied from {source} to {target}.'),
  choosePriceList(ar: 'اختر قائمة الأسعار المستهدفة', en: 'Choose a target price list'),
  selectionActions(ar: 'إجراءات', en: 'Actions'),
  selectedCount(ar: '{count} محدد', en: '{count} selected'),
  singleTargetRequired(ar: 'اختر متغيراً واحداً لهذا الإجراء.', en: 'Select exactly one variant for this action.');

  const SalesUnitsPanelKeys({required this.ar, required this.en});

  @override
  final String ar;
  @override
  final String en;

  @override
  String get key => 'cat02.salesUnitsPanel.$name';
}
