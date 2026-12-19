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
  pricingTab(ar: 'التسعير', en: 'Pricing'),
  noBrand(ar: 'بدون ماركة', en: 'No brand'),
  variantsCount(ar: 'المتغيرات: {count}', en: 'Variants: {count}'),
  previewTitle(ar: 'المعاينة', en: 'Preview'),
  identityStage(ar: 'الهوية', en: 'Identity'),
  configurationStage(ar: 'الإعداد', en: 'Configuration'),
  salesUnitsStage(ar: 'وحدات البيع', en: 'Sales units'),
  visualContentStage(ar: 'المحتوى المرئي', en: 'Visual content'),
  reviewStage(ar: 'المراجعة', en: 'Review'),
  identityGroup(ar: 'الهوية', en: 'Identity'),
  classificationGroup(ar: 'التصنيف والوصف', en: 'Classification'),
  advancedGroup(ar: 'إعدادات متقدمة', en: 'Advanced settings'),
  configurationColorsTab(ar: 'ألوان المنتج', en: 'Product colors'),
  configurationSizesTab(
    ar: 'مجموعات ومقاسات المنتج',
    en: 'Product size groups and sizes',
  ),
  barcodesTab(ar: 'الباركود', en: 'Barcodes'),
  saveWithDefinition(
    ar: 'يُحفظ مع تعريف المنتج',
    en: 'Saved with product definition',
  ),
  previewPending(
    ar: 'ستظهر المعاينة هنا عند تنفيذ مرحلة المعاينة.',
    en: 'The preview will appear here when the preview stage is implemented.',
  ),
  unsavedChanges(ar: 'تغييرات غير محفوظة', en: 'Unsaved changes'),
  pendingChanges(ar: 'التغييرات', en: 'Changes'),
  saving(ar: 'جارٍ الحفظ', en: 'Saving'),
  saved(ar: 'تم الحفظ', en: 'Saved'),
  conflict(ar: 'تعارض في إصدار المنتج', en: 'Product version conflict'),
  saveFailed(ar: 'تعذر حفظ التغييرات', en: 'Could not save changes'),
  lastSaved(ar: 'آخر حفظ', en: 'Last saved'),
  discardChanges(ar: 'تجاهل التعديلات', en: 'Discard changes'),
  discardTitle(ar: 'تجاهل التعديلات؟', en: 'Discard changes?'),
  discardMessage(
    ar: 'سيتم فقد جميع التعديلات غير المحفوظة في الأقسام المفتوحة.',
    en: 'All unsaved changes in the open sections will be lost.',
  ),
  conflictTitle(
    ar: 'تم تعديل المنتج في مكان آخر',
    en: 'Product changed elsewhere',
  ),
  conflictMessage(
    ar: 'لا يمكن حفظ تعديلاتك فوق إصدار أحدث. أعد تحميل بيانات المنتج وتجاهل تعديلاتك الحالية؟',
    en: 'Your changes cannot overwrite a newer version. Reload the product and discard your current edits?',
  ),
  reloadAndDiscard(
    ar: 'إعادة التحميل وتجاهل تعديلاتي',
    en: 'Reload and discard my changes',
  ),
  goToSection(ar: 'الانتقال إلى القسم', en: 'Go to section'),
  leaveWithUnsavedChanges(
    ar: 'لديك تغييرات غير محفوظة. هل تريد تجاهلها ومغادرة الصفحة؟',
    en: 'You have unsaved changes. Discard them and leave this page?',
  ),
  discardAndLeave(ar: 'تجاهل ومغادرة', en: 'Discard and leave');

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
