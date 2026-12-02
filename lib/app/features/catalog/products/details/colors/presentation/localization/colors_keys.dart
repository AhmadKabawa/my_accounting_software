import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductColorsKeys implements AppKey {
  paletteTitle(ar: 'ألوان المنتج', en: 'Product colors'),
  paletteDescription(
    ar: 'الألوان البسيطة والمركبة المرتبطة بالمنتج.',
    en: 'Simple and compound colors assigned to this product.',
  ),
  addColorTitle(ar: 'إضافة لون للمنتج', en: 'Add product color'),
  addColorDescription(
    ar: 'إضافة لون إلى تعريف المنتج.',
    en: 'Add a color to the product definition.',
  );

  const ProductColorsKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.colors.$name';
}
