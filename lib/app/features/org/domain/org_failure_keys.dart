import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum OrgFailureKeys implements AppKey {
  duplicateCode(ar: 'الرمز مستخدم مسبقاً', en: 'Code already in use');

  const OrgFailureKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'org.failure.$name';
}
