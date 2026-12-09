import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductPreviewKeys implements AppKey {
  columnTitle(ar: 'معاينة المنتج', en: 'Product preview'),
  columnDescription(
    ar: 'اضغط لعرض تفاصيل المنتج وصوره.',
    en: 'Expand to view product details and images.',
  ),
  untitled(ar: 'منتج بدون اسم', en: 'Untitled product'),
  modelCode(ar: 'رمز الموديل', en: 'Model code'),
  brand(ar: 'الماركة', en: 'Brand'),
  category(ar: 'التصنيف', en: 'Category'),
  productType(ar: 'نوع المنتج', en: 'Product type'),
  imageAlt(ar: 'صورة المنتج', en: 'Product image'),
  statusDraft(ar: 'مسودة', en: 'Draft'),
  statusPublished(ar: 'منشور', en: 'Published'),
  statusArchived(ar: 'مؤرشف', en: 'Archived'),

  imagesEmpty(ar: 'لا توجد صور بعد', en: 'No images yet'),
  imageTypeFront(ar: 'أمامية', en: 'Front'),
  imageTypeBack(ar: 'خلفية', en: 'Back'),
  imageTypeDetail(ar: 'تفصيل', en: 'Detail'),
  imageTypeFabric(ar: 'قماش', en: 'Fabric'),
  imageTypeOther(ar: 'أخرى', en: 'Other'),

  colorsTitle(ar: 'الألوان', en: 'Colors'),
  colorsEmpty(ar: 'لم تُضف ألوان بعد', en: 'No colors added yet'),

  sizesTitle(ar: 'المقاسات', en: 'Sizes'),
  sizesEmpty(ar: 'لم تُحدد مقاسات بعد', en: 'No sizes defined yet'),

  variantsCount(ar: 'المتغيرات: {count}', en: 'Variants: {count}'),
  barcodesCount(ar: 'الباركود: {count}', en: 'Barcodes: {count}'),

  priceTitle(ar: 'السعر', en: 'Price'),
  priceRestricted(
    ar: 'السعر مخفي حسب صلاحياتك',
    en: 'Price is hidden for your permissions',
  ),
  priceNotSet(ar: 'لم يُحدد السعر بعد', en: 'Price not set yet'),

  completenessTitle(ar: 'اكتمال المنتج', en: 'Product completeness'),
  completenessDone(ar: 'المنتج مكتمل', en: 'Product is complete'),
  completenessMissing(
    ar: 'يوجد {count} عناصر ناقصة',
    en: '{count} items are missing',
  ),
  loadFailed(ar: 'تعذر بناء معاينة المنتج.', en: 'The product preview could not be built.'),
  retry(ar: 'إعادة المحاولة', en: 'Retry');

  const ProductPreviewKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.preview.$name';
}
