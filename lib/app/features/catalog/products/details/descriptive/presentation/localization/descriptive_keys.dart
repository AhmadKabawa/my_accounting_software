import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductDescriptiveKeys implements AppKey {
  classificationTitle(ar: 'التصنيف الوصفي', en: 'Descriptive classification'),
  classificationDescription(
    ar: 'البيانات الوصفية للمنتج.',
    en: 'Descriptive product classifications.',
  ),
  materialsTitle(ar: 'الخامات والتركيب', en: 'Materials and composition'),
  materialsDescription(
    ar: 'الخامات ونسب تركيب المنتج.',
    en: 'Materials and product composition.',
  );

  const ProductDescriptiveKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.descriptive.$name';
}
