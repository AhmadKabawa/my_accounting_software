import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum FinanceKeys implements AppKey {
  title(ar: 'العملات وأسعار الصرف', en: 'Currencies & exchange rates'),
  group(ar: 'إدارة الشؤون المالية', en: 'Finance management'),
  overviewSubtitle(ar: 'إدارة الحسابات النقدية والبنوك والبيانات المالية من مكان واحد.', en: 'Manage financial accounts, cashboxes, banks and finance records in one place.'),
  overviewSearch(ar: 'بحث في المالية', en: 'Search finance'),
  overviewSearchHint(ar: 'ابحث عن قسم أو وظيفة', en: 'Search finance areas'),
  overviewNoResults(ar: 'لا توجد أقسام مطابقة', en: 'No matching finance areas'),
  accountsDescription(ar: 'إدارة الحسابات المالية المستخدمة في القيود والحركات.', en: 'Manage financial accounts used by entries and transactions.'),
  cashboxesDescription(ar: 'متابعة الصناديق النقدية وأرصدتها وحركاتها.', en: 'Manage cashboxes, balances and cash movements.'),
  banksDescription(ar: 'إدارة الحسابات البنكية ومعلوماتها المرتبطة.', en: 'Manage bank accounts and their related information.'),
  categoriesDescription(ar: 'تنظيم تصنيفات المصروفات وأسباب الدفعات.', en: 'Organize expense categories and payment reasons.'),
  balancesDescription(ar: 'مراجعة الأرصدة المالية ضمن نطاق الصلاحية المتاح.', en: 'Review financial balances within the permitted scope.'),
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
