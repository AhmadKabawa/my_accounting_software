import 'package:accounting_software/app/core/localization/translations/app_key.dart';

/// Stable validation and failure texts shared by pricing domain and presentation.
enum PricingFailureKeys implements AppKey {
  duplicate(ar: 'هذا الرمز مستخدم بالفعل', en: 'This code is already in use'),
  reference(
    ar: 'تعذر حفظ الارتباط؛ تحقق من القيمة المختارة',
    en: 'The selected reference could not be saved',
  ),
  required(ar: 'هذا الحقل مطلوب', en: 'This field is required'),
  conflictWarning(
    ar: 'توجد قاعدة فعّالة أخرى بنفس النطاق والقائمة والأولوية',
    en: 'Another active rule has the same scope, list and priority',
  );

  const PricingFailureKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'pricing.$name';
}
