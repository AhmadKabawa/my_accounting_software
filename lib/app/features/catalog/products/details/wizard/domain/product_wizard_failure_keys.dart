import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductWizardFailureKeys implements AppKey {
  slugConflict(
    ar: 'تعذر إنشاء رمز رابط فريد بعد عدة محاولات. حاول مرة أخرى.',
    en: 'Could not generate a unique product slug after several attempts. Try again.',
  );

  const ProductWizardFailureKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.wizard.failure.$name';
}
