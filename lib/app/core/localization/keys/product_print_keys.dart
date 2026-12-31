import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductPrintKeys implements AppKey {
  sku('productprint.sku', ar: 'رمز المنتج', en: 'SKU'),
  barcode('productprint.barcode', ar: 'الباركود', en: 'Barcode'),
  productName(
    'productprint.product_name',
    ar: 'اسم المنتج',
    en: 'Product name',
  ),
  previousPrice('productprint.previous_price', ar: 'السعر قبل الحسم', en: 'Previous price'),
  price('productprint.price', ar: 'السعر', en: 'Price'),
  brandLogo('productprint.brand_logo', ar: 'لوغو الماركة', en: 'Brand logo'),
  brand('productprint.brand', ar: 'الماركة', en: 'Brand'),
  modelCode('productprint.model_code', ar: 'رمز الموديل', en: 'Model code'),
  size('productprint.size', ar: 'المقاس', en: 'Size'),
  color('productprint.color', ar: 'اللون', en: 'Color'),
  colorParts('productprint.color_parts', ar: 'أجزاء اللون', en: 'Color parts'),
  materials('productprint.materials', ar: 'الخامات', en: 'Materials'),
  fabrics('productprint.fabrics', ar: 'الأقمشة', en: 'Fabrics'),
  care('productprint.care', ar: 'تعليمات العناية', en: 'Care instructions'),
  origin('productprint.origin', ar: 'بلد المنشأ', en: 'Country of origin'),
  description('productprint.description', ar: 'الوصف', en: 'Description'),
  priceAll(
    'productprint.price_all',
    ar: 'الأسعار حسب القائمة والعملة',
    en: 'Prices by list and currency',
  );

  const ProductPrintKeys(this.key, {required this.ar, required this.en});

  @override
  final String key;
  @override
  final String ar;
  @override
  final String en;
}
