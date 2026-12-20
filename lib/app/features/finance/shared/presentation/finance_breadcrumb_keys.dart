import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum FinanceBreadcrumbKeys implements AppKey {
  loadingParent(ar: 'جارٍ تحميل الاسم…', en: 'Loading name…');

  const FinanceBreadcrumbKeys({required this.ar, required this.en});

  @override
  final String ar;

  @override
  final String en;

  @override
  String get key => 'finance.breadcrumb.$name';
}
