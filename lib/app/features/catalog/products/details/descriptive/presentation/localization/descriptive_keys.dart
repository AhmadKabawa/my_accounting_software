import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductDescriptiveKeys implements AppKey {
  descriptionTitle(ar: 'الوصف', en: 'Description'),
  descriptionLabel(ar: 'وصف المنتج', en: 'Product description'),
  descriptionContentDescription(
    ar: 'اكتب وصفاً موجزاً يوضح تفاصيل المنتج.',
    en: 'Write a concise description of the product.',
  ),
  characterCount(ar: '{count}/2000 حرف', en: '{count}/2000 characters'),
  classificationTitle(ar: 'التصنيف الوصفي', en: 'Descriptive classification'),
  classificationDescription(
    ar: 'البيانات الوصفية للمنتج.',
    en: 'Descriptive product classifications.',
  ),
  materialsTitle(ar: 'الخامات', en: 'Materials'),
  materialsDescription(
    ar: 'الخامات ونسبها في المنتج.',
    en: 'Materials and their percentages in the product.',
  ),
  loadFailed(
    ar: 'تعذر تحميل بيانات التصنيف الوصفي.',
    en: 'Could not load descriptive data.',
  ),
  materialCompositionTitle(ar: 'نسب تركيب الخامات', en: 'Material composition'),
  materialPercentageLabel(ar: 'النسبة المئوية', en: 'Percentage'),
  materialPercentageRequired(
    ar: 'أدخل نسبة كل خامة.',
    en: 'Enter a percentage for each material.',
  ),
  materialPercentageInvalid(
    ar: 'أدخل نسبة أكبر من صفر ولا تتجاوز 100.',
    en: 'Enter a percentage greater than zero and no more than 100.',
  ),
  materialPercentageTotal(
    ar: 'يجب أن يساوي مجموع نسب الخامات 100%.',
    en: 'Material percentages must total 100%.',
  ),
  materialPercentageSum(
    ar: 'مجموع النسب الحالي: {total}%',
    en: 'Current percentage total: {total}%',
  ),
  primaryMaterialLabel(ar: 'الخامة الأساسية', en: 'Primary material'),
  primaryFabricLabel(ar: 'نوع القماش الأساسي', en: 'Primary fabric type'),
  fabricsTitle(ar: 'أنواع الأقمشة', en: 'Fabric types'),
  fabricsDescription(
    ar: 'أنواع الأقمشة المرتبطة بالمنتج.',
    en: 'Fabric types associated with the product.',
  );

  const ProductDescriptiveKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.descriptive.$name';
}
