import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum FinanceKeys implements AppKey {
  title(ar: 'العملات وأسعار الصرف', en: 'Currencies & exchange rates'),
  group(ar: 'إدارة العملات', en: 'Currency management');

  const FinanceKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'finance.nav.$name';
}
