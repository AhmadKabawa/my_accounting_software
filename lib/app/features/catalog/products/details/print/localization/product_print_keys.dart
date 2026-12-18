import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductPrintKeys implements AppKey {
  sku(ar: 'رمز المنتج', en: 'SKU'),
  barcode(ar: 'الباركود', en: 'Barcode'),
  productName(ar: 'اسم المنتج', en: 'Product name'),
  price(ar: 'السعر', en: 'Price'),
  brand(ar: 'الماركة', en: 'Brand'),
  modelCode(ar: 'رمز الموديل', en: 'Model code'),
  size(ar: 'المقاس', en: 'Size'),
  color(ar: 'اللون', en: 'Color'),
  colorParts(ar: 'أجزاء اللون', en: 'Color parts'),
  materials(ar: 'الخامات', en: 'Materials'),
  fabrics(ar: 'الأقمشة', en: 'Fabrics'),
  care(ar: 'تعليمات العناية', en: 'Care instructions'),
  origin(ar: 'بلد المنشأ', en: 'Country of origin'),
  description(ar: 'الوصف', en: 'Description'),
  priceAll(ar: 'الأسعار والعملات', en: 'Prices by currency');

  const ProductPrintKeys({required this.ar, required this.en});

  @override
  final String ar;
  @override
  final String en;

  @override
  String get key => 'productPrint.$name';
}
