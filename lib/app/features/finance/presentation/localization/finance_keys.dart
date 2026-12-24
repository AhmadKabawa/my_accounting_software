import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum FinanceKeys implements AppKey {
  title(ar: 'العملات وأسعار الصرف', en: 'Currencies & exchange rates'),
  group(ar: 'إدارة العملات', en: 'Currency management'),
  overviewSubtitle(ar: 'إدارة العملات وأسعار الصرف من مكان واحد.', en: 'Manage currencies and exchange rates in one place.'),
  overviewSearch(ar: 'بحث في الإدارة المالية', en: 'Search finance'),
  overviewSearchHint(ar: 'ابحث عن قسم أو وظيفة', en: 'Search finance areas'),
  overviewNoResults(ar: 'لا توجد أقسام مطابقة', en: 'No matching finance areas'),
  currenciesDescription(ar: 'إدارة العملات ورموزها وإعدادات التقريب والعملة الأساسية.', en: 'Manage currencies, symbols, rounding settings and the base currency.'),
  exchangeRatesDescription(ar: 'متابعة أسعار الصرف التاريخية واعتماد الأسعار بين العملات.', en: 'Review historical exchange rates and approval between currencies.');

  const FinanceKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'finance.nav.$name';
}
