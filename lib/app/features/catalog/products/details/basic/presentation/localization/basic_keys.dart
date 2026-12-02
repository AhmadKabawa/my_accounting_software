import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductBasicKeys implements AppKey {
  basicInfoTitle(ar: 'المعلومات الأساسية', en: 'Basic information'),
  basicInfoDescription(
    ar: 'بيانات تعريف المنتج الأساسية.',
    en: 'Core product identity fields.',
  ),
  catalogPlacementTitle(ar: 'مكان المنتج في الكتالوج', en: 'Catalog placement'),
  catalogPlacementDescription(
    ar: 'نوع المنتج والتصنيفات والأجناس المرتبطة به.',
    en: 'Product type, categories and genders.',
  ),
  advancedSettingsTitle(ar: 'إعدادات متقدمة', en: 'Advanced settings'),
  advancedSettingsDescription(
    ar: 'إعدادات التعريف المتقدمة للمنتج.',
    en: 'Advanced product definition settings.',
  );

  const ProductBasicKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.basic.$name';
}
