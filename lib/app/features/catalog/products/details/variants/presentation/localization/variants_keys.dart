import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductVariantsKeys implements AppKey {
  variantsTitle(ar: 'متغيرات المنتج', en: 'Product variants'),
  variantsDescription(
    ar: 'متغيرات المنتج الناتجة عن الألوان والمقاسات.',
    en: 'Product variants derived from colors and sizes.',
  ),
  skuPreview(ar: 'معاينة SKU', en: 'SKU preview'),
  manualSku(ar: 'SKU يدوي', en: 'Manual SKU'),
  modelCode(ar: 'رمز النموذج', en: 'Model code'),
  colorCode(ar: 'رمز اللون', en: 'Color code'),
  sizeCode(ar: 'رمز المقاس', en: 'Size code'),
  advanced(ar: 'متقدم', en: 'Advanced');

  const ProductVariantsKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.variants.$name';
}
