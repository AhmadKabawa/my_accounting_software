import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum SalesUnitsShellKeys implements AppKey {
  select(ar: 'تحديد', en: 'Select');

  const SalesUnitsShellKeys({required this.ar, required this.en});

  @override
  final String ar;
  @override
  final String en;

  @override
  String get key => 'cat02.salesUnitsShell.$name';
}
