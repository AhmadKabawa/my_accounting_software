import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductPrintKeys implements AppKey {
  sku('productPrint.sku', ar: 'رمز المنتج', en: 'SKU'),
  barcode('productPrint.barcode', ar: 'الباركود', en: 'Barcode'),
  productName(
    'productPrint.product_name',
    ar: 'اسم المنتج',
    en: 'Product name',
  ),
  price('productPrint.price', ar: 'السعر', en: 'Price'),
  brand('productPrint.brand', ar: 'الماركة', en: 'Brand'),
  modelCode('productPrint.model_code', ar: 'رمز الموديل', en: 'Model code'),
  size('productPrint.size', ar: 'المقاس', en: 'Size'),
  color('productPrint.color', ar: 'اللون', en: 'Color'),
  colorParts('productPrint.color_parts', ar: 'أجزاء اللون', en: 'Color parts'),
  materials('productPrint.materials', ar: 'الخامات', en: 'Materials'),
  fabrics('productPrint.fabrics', ar: 'الأقمشة', en: 'Fabrics'),
  care('productPrint.care', ar: 'تعليمات العناية', en: 'Care instructions'),
  origin('productPrint.origin', ar: 'بلد المنشأ', en: 'Country of origin'),
  description('productPrint.description', ar: 'الوصف', en: 'Description'),
  priceAll(
    'productPrint.price_all',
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
