import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum SalesUnitsShellKeys implements AppKey {
  select(ar: 'تحديد', en: 'Select'),
  primaryAdd(ar: 'إضافة', en: 'Add'),
  primaryPricing(ar: 'تسعير', en: 'Pricing'),
  primaryGenerate(ar: 'توليد ({count})', en: 'Generate ({count})'),
  primaryLabels(ar: 'ملصقات', en: 'Labels'),
  primarySummary(ar: 'ملخص', en: 'Summary'),
  emptyRows(ar: 'لا توجد وحدات بيع لعرضها', en: 'No sales units to display'),
  alertsCount(ar: 'تنبيهات ({count})', en: 'Alerts ({count})'),
  selectedPriceLists(ar: 'قوائم الأسعار', en: 'Price lists'),
  sectionTitle(ar: 'وحدات البيع', en: 'Sales units'),
  statusImmediate(ar: 'يُحفظ فوراً', en: 'Saved immediately'),
  statusReadOnly(ar: 'للقراءة فقط', en: 'Read only'),
  statusDraft(ar: 'مسودة', en: 'Draft'),
  addVariant(ar: 'إضافة وحدة', en: 'Add variant');

  const SalesUnitsShellKeys({required this.ar, required this.en});

  @override
  final String ar;
  @override
  final String en;

  @override
  String get key => 'cat02.salesUnitsShell.$name';
}
