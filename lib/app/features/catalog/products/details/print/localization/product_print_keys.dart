import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductPrintKeys implements AppKey {
  sku('product_print.sku', ar: 'رمز المنتج', en: 'SKU'),
  barcode('product_print.barcode', ar: 'الباركود', en: 'Barcode'),
  productName(
    'product_print.product_name',
    ar: 'اسم المنتج',
    en: 'Product name',
  ),
  price('product_print.price', ar: 'السعر', en: 'Price'),
  brand('product_print.brand', ar: 'الماركة', en: 'Brand'),
  modelCode('product_print.model_code', ar: 'رمز الموديل', en: 'Model code'),
  size('product_print.size', ar: 'المقاس', en: 'Size'),
  color('product_print.color', ar: 'اللون', en: 'Color'),
  colorParts('product_print.color_parts', ar: 'أجزاء اللون', en: 'Color parts'),
  materials('product_print.materials', ar: 'الخامات', en: 'Materials'),
  fabrics('product_print.fabrics', ar: 'الأقمشة', en: 'Fabrics'),
  care('product_print.care', ar: 'تعليمات العناية', en: 'Care instructions'),
  origin('product_print.origin', ar: 'بلد المنشأ', en: 'Country of origin'),
  description('product_print.description', ar: 'الوصف', en: 'Description'),
  priceAll(
    'product_print.price_all',
    ar: 'الأسعار والعملات',
    en: 'Prices by currency',
  );

  const ProductPrintKeys(
    this.key, {
    required this.ar,
    required this.en,
  });

  @override
  final String key;
  @override
  final String ar;
  @override
  final String en;
}
