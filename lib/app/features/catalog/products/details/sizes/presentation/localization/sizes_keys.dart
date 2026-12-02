import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductSizesKeys implements AppKey {
  selectionTitle(
    ar: 'مجموعات ومقاسات المنتج',
    en: 'Product size groups and sizes',
  ),
  selectionDescription(
    ar: 'اختيار مجموعات المقاسات والمقاسات المتاحة للمنتج.',
    en: 'Choose the size groups and sizes available for this product.',
  );

  const ProductSizesKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.sizes.$name';
}
