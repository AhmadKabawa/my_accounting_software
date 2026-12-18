import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductPublishKeys implements AppKey {
  statusDraft(ar: 'مسودة', en: 'Draft'),
  statusPublished(ar: 'منشور', en: 'Published'),
  statusArchived(ar: 'مؤرشف', en: 'Archived'),
  statusOther(ar: 'حالة غير معروفة', en: 'Unknown status'),
  statusUnknown(ar: 'حالة غير معروفة', en: 'Unknown status'),
  reviewTitle(ar: 'مراجعة المنتج', en: 'Product review'),
  reviewDescription(
    ar: 'مراجعة اكتمال تعريف المنتج قبل النشر.',
    en: 'Review product definition readiness before publishing.',
  ),
  statusMeaningDraft(
    ar: 'المنتج مسودة ويمكن استكمال بياناته ثم نشره.',
    en: 'This product is a draft; complete its details before publishing.',
  ),
  statusMeaningPublished(
    ar: 'المنتج منشور ومتاح للاستخدام وفق صلاحيات النظام.',
    en: 'This product is published and available according to system permissions.',
  ),
  statusMeaningArchived(
    ar: 'المنتج مؤرشف ويمكن استعادته كمسودة.',
    en: 'This product is archived and can be restored as a draft.',
  ),
  publish(ar: 'نشر', en: 'Publish'),
  archive(ar: 'أرشفة', en: 'Archive'),
  restore(ar: 'استعادة', en: 'Restore'),
  lastUpdated(ar: 'آخر تحديث', en: 'Last updated'),
  saveNow(ar: 'حفظ الآن', en: 'Save now'),
  dirtyWarning(
    ar: 'لديك تغييرات غير محفوظة. احفظها قبل النشر.',
    en: 'You have unsaved changes. Save them before publishing.',
  ),
  unsavedSectionsTitle(ar: 'أقسام بحاجة إلى حفظ', en: 'Sections needing save'),
  unsavedBadge(ar: 'غير محفوظ', en: 'Unsaved'),
  unsavedBasic(ar: 'البيانات الأساسية', en: 'Basic information'),
  unsavedCategories(ar: 'التصنيفات', en: 'Categories'),
  unsavedGenders(ar: 'الفئات المستهدفة', en: 'Target genders'),
  unsavedSizes(ar: 'المقاسات', en: 'Sizes'),
  unsavedColors(ar: 'الألوان', en: 'Colors'),
  unsavedDescriptive(
    ar: 'الوصف والخامات والأقمشة',
    en: 'Description, materials and fabrics',
  ),
  unsavedAttributes(ar: 'الخصائص', en: 'Attributes'),
  unsavedVariants(ar: 'المتغيرات', en: 'Variants'),
  unsavedBarcodes(ar: 'الباركود', en: 'Barcodes'),
  unsavedImages(ar: 'الصور', en: 'Images'),
  goToSection(ar: 'فتح القسم', en: 'Open section'),
  missingRequiredTitle(
    ar: 'نواقص تمنع النشر',
    en: 'Required items prevent publishing',
  ),
  readinessNotLoaded(
    ar: 'تعذر التحقق من جميع المتطلبات الإلزامية. أعد تحميل المراجعة قبل النشر.',
    en: 'Required readiness checks are incomplete. Reload the review before publishing.',
  ),
  publishBlocked(
    ar: 'أكمل جميع المتطلبات الإلزامية قبل نشر المنتج.',
    en: 'Complete all required items before publishing the product.',
  ),
  staleStatus(
    ar: 'تغيرت حالة المنتج في مكان آخر. أعد تحميل المراجعة.',
    en: 'The product status changed elsewhere. Reload the review.',
  ),
  statusChangeNotConfirmed(
    ar: 'لم يتم تأكيد تغيير الحالة. تحقق من صلاحيتك وأعد تحميل المنتج.',
    en: 'The status change was not confirmed. Check your permission and reload the product.',
  ),
  reviewLoadFailed(
    ar: 'تعذر تحميل مراجعة المنتج.',
    en: 'Could not load product review.',
  ),
  noReviewGaps(ar: 'لا توجد نواقص إلزامية.', en: 'There are no required gaps.'),
  pricesManagedElsewhere(
    ar: 'تُدار الأسعار والتكاليف في مساحاتها وليست جزءاً من هذه الشاشة.',
    en: 'Prices and costs are managed in their own areas, not on this screen.',
  ),
  pricingReminder(
    ar: 'توجد متغيرات بلا سعر أو تكلفة؛ راجع تبويب التسعير. هذه ملاحظة لا تمنع النشر.',
    en: 'Some variants have no price or cost. Review the pricing tab. This reminder does not block publishing.',
  ),
  goPricing(ar: 'فتح التسعير', en: 'Open pricing'),
  archivedNotice(
    ar: 'هذا المنتج مؤرشف. يمكنك استعادته كمسودة.',
    en: 'This product is archived. You can restore it as a draft.',
  ),
  confirmArchive(
    ar: 'يُؤرشف المنتج ويمكن استعادته كمسودة.',
    en: 'The product will be archived and can be restored as a draft.',
  ),
  confirmRestore(
    ar: 'سيعود المنتج إلى مسودة ويحتاج إلى إعادة نشر.',
    en: 'The product returns to draft and must be published again.',
  ),
  confirmPublishGaps(
    ar: 'توجد {count} فجوات تنبيهية. هل تريد المتابعة؟',
    en: 'There are {count} advisory gaps. Continue?',
  ),
  stepBasic(ar: 'البيانات الأساسية', en: 'Basic information'),
  stepClassification(ar: 'التصنيفات والنوع', en: 'Classification and type'),
  stepColors(ar: 'الألوان', en: 'Colors'),
  stepSizes(ar: 'المقاسات', en: 'Sizes'),
  stepVariants(ar: 'المتغيرات', en: 'Variants'),
  stepBarcodes(ar: 'الباركود وSKU', en: 'Barcodes and SKU'),
  stepImages(ar: 'الصور والإضافات', en: 'Images and additions'),
  stepReview(ar: 'المراجعة والنشر', en: 'Review and publishing'),
  stateBlocking(ar: 'مطلوب', en: 'Required'),
  stateOptionalMissing(ar: 'اختياري غير مضاف', en: 'Optional missing'),
  stateNotApplicable(ar: 'لا ينطبق', en: 'Not applicable'),
  stateNotStarted(ar: 'لم تبدأ', en: 'Not started'),
  stateComplete(ar: 'مكتملة', en: 'Complete'),
  stateUnknown(ar: 'غير معروف', en: 'Unknown'),
  stepsComplete(
    ar: '{complete} من {total} خطوات مكتملة',
    en: '{complete} of {total} steps complete',
  ),
  reviewEmpty(
    ar: 'جاهزية المنتج مكتملة ولا توجد عناصر لعرضها.',
    en: 'Product readiness is complete; there are no items to show.',
  ),
  retry(ar: 'إعادة المحاولة', en: 'Retry'),
  noPermission(
    ar: 'لا تملك صلاحية إدارة حالة المنتج.',
    en: 'You do not have permission to manage product status.',
  ),
  advisoryGaps(ar: 'ملاحظات اختيارية', en: 'advisory items'),
  itemName(ar: 'اسم المنتج', en: 'Product name'),
  itemProductType(ar: 'نوع المنتج', en: 'Product type'),
  itemPrimaryCategory(ar: 'التصنيف الأساسي', en: 'Primary category'),
  itemGenders(ar: 'الفئات المستهدفة', en: 'Target genders'),
  itemRequiredAttributes(ar: 'الخصائص الإلزامية', en: 'Required attributes'),
  itemColors(ar: 'الألوان', en: 'Colors'),
  itemSizes(ar: 'المقاسات', en: 'Sizes'),
  itemActiveVariants(ar: 'المتغيرات النشطة', en: 'Active variants'),
  itemVariantsWithoutBarcode(
    ar: 'متغيرات بلا باركود',
    en: 'Variants without barcode',
  ),
  itemPrimaryImage(ar: 'الصورة الأساسية', en: 'Primary image'),
  itemVariantsWithoutPrice(ar: 'متغيرات بلا سعر', en: 'Variants without price'),
  itemPublished(ar: 'حالة النشر', en: 'Publishing status'),
  requiredAttribute(ar: 'خاصية إلزامية', en: 'Required attribute'),
  requiredOptionSet(ar: 'مجموعة خيارات إلزامية', en: 'Required option set'),
  advisoryNoVariants(ar: 'لا توجد متغيرات نشطة', en: 'No active variants'),
  advisoryNoBarcode(ar: 'متغيرات بلا باركود', en: 'Variants without barcode'),
  advisoryNoPrimaryImage(ar: 'لا توجد صورة أساسية', en: 'No primary image'),
  advisoryNoPrice(ar: 'متغيرات بلا سعر', en: 'Variants without price'),
  goToItem(ar: 'الانتقال إلى الحقل', en: 'Go to field'),
  optionSetNoEditor(
    ar: 'لا يوجد محرر لهذه المجموعة في صفحة التفاصيل حالياً.',
    en: 'This option set has no editor on the details page yet.',
  );

  const ProductPublishKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.publish.$name';
}
