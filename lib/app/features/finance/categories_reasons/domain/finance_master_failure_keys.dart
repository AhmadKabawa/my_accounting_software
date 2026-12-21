import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum FinanceMasterFailureKeys implements AppKey {
  duplicate(
    ar: 'الرمز مستخدم مسبقاً. اختر رمزاً آخر.',
    en: 'This code is already in use. Choose another.',
  ),
  invalid(ar: 'راجع الحقول المطلوبة والقيم المسموحة.', en: 'Check required fields and allowed values.'),
  invalidGl(ar: 'اختر حساباً فعالاً وقابلاً للترحيل.', en: 'Choose an active, postable GL account.');

  const FinanceMasterFailureKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'finance.categoriesReasons.$name';
}
