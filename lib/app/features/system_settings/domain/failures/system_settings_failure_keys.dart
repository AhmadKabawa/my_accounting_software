import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum SystemSettingsFailureKeys implements AppKey {
  readinessUnverified(
    ar: 'تعذر التحقق من جاهزية الأرصدة الافتتاحية.',
    en: 'Opening readiness could not be verified.',
  );

  const SystemSettingsFailureKeys({required this.ar, required this.en});

  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'systemsettingsfailure.$name';
}
