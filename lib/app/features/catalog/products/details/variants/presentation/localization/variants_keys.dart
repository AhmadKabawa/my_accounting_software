import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductVariantsKeys implements AppKey {
  variantsTitle(ar: 'متغيرات المنتج', en: 'Product variants'),
  variantsDescription(
    ar: 'متغيرات المنتج الناتجة عن الألوان والمقاسات.',
    en: 'Product variants derived from colors and sizes.',
  );

  const ProductVariantsKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.variants.$name';
}
