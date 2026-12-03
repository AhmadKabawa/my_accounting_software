import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductDetailsShellKeys implements AppKey {
  pageTitle(ar: 'تفاصيل المنتج', en: 'Product details'),
  catalogLabel(ar: 'الكتالوج', en: 'Catalog'),
  productsLabel(ar: 'المنتجات', en: 'Products'),
  productNumber(ar: 'رقم المنتج:', en: 'Product ID:'),
  statusDraft(ar: 'مسودة', en: 'Draft'),
  statusPublished(ar: 'منشور', en: 'Published'),
  statusArchived(ar: 'مؤرشف', en: 'Archived'),
  statusOther(ar: 'حالة المنتج', en: 'Product status'),
  reviewProduct(ar: 'مراجعة المنتج', en: 'Review product'),
  notFoundTitle(ar: 'المنتج غير موجود', en: 'Product not found'),
  notFoundDescription(
    ar: 'قد يكون المنتج قد حُذف أو لم يعد متاحاً.',
    en: 'The product may have been deleted or is no longer available.',
  ),
  permissionTitle(ar: 'لا تملك صلاحية العرض', en: 'Access denied'),
  permissionDescription(
    ar: 'ليس لديك إذن لعرض تفاصيل هذا المنتج.',
    en: 'You do not have permission to view this product.',
  ),
  loadErrorTitle(ar: 'تعذر تحميل المنتج', en: 'Could not load product'),
  loadErrorDescription(
    ar: 'تحقق من الاتصال ثم حاول مرة أخرى.',
    en: 'Check your connection and try again.',
  ),
  retry(ar: 'إعادة المحاولة', en: 'Retry'),
  backToProducts(ar: 'العودة إلى المنتجات', en: 'Back to products'),
  brandLabel(ar: 'الماركة', en: 'Brand'),
  variantsLabel(ar: 'المتغيرات', en: 'Variants'),
  noBrand(ar: 'بدون ماركة', en: 'No brand'),
  identityStage(ar: 'الهوية', en: 'Identity'),
  configurationStage(ar: 'الإعداد', en: 'Configuration'),
  salesUnitsStage(ar: 'وحدات البيع', en: 'Sales units'),
  visualContentStage(ar: 'المحتوى المرئي', en: 'Visual content'),
  reviewStage(ar: 'المراجعة', en: 'Review'),
  identityGroup(ar: 'الهوية', en: 'Identity'),
  classificationGroup(ar: 'التصنيف والوصف', en: 'Classification'),
  advancedGroup(ar: 'إعدادات متقدمة', en: 'Advanced settings'),
  saveWithDefinition(
    ar: 'يُحفظ مع تعريف المنتج',
    en: 'Saved with product definition',
  ),
  previewPending(
    ar: 'ستظهر المعاينة هنا عند تنفيذ مرحلة المعاينة.',
    en: 'The preview will appear here when the preview stage is implemented.',
  );

  const ProductDetailsShellKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.shell.$name';

  static const stageKeys = [
    identityStage,
    configurationStage,
    salesUnitsStage,
    visualContentStage,
    reviewStage,
  ];
}
