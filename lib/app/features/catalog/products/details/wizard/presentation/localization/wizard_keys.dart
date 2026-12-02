import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductWizardKeys implements AppKey {
  pageTitle(ar: 'إنشاء منتج', en: 'Create product'),
  pageDescription(
    ar: 'سيظهر معالج إنشاء المنتج هنا بعد تنفيذ المعالج.',
    en: 'The product creation wizard will be available when implemented.',
  );

  const ProductWizardKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.wizard.$name';
}
