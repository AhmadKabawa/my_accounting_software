import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductImagesKeys implements AppKey {
  imagesTitle(ar: 'صور المنتج', en: 'Product images'),
  imagesDescription(
    ar: 'صور المنتج وصور ألوانه.',
    en: 'Product and color images.',
  );

  const ProductImagesKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.images.$name';
}
