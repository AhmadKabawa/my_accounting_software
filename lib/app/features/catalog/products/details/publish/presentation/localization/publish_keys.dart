import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductPublishKeys implements AppKey {
  reviewTitle(ar: 'مراجعة المنتج', en: 'Product review'),
  reviewDescription(ar: 'عرض حالة اكتمال تعريف المنتج والنواقص بالتفصيل.', en: 'View product readiness and detailed missing items.'),
  reviewLoadFailed(ar: 'تعذر تحميل مراجعة المنتج.', en: 'Could not load product review.'),
  retry(ar: 'إعادة المحاولة', en: 'Retry'),
  statusDraft(ar: 'مسودة', en: 'Draft'),
  statusPublished(ar: 'منشور', en: 'Published'),
  statusArchived(ar: 'مؤرشف', en: 'Archived'),
  statusUnknown(ar: 'حالة غير معروفة', en: 'Unknown status'),
  statusMeaningDraft(ar: 'المنتج ما زال مسودة.', en: 'The product is still a draft.'),
  statusMeaningPublished(ar: 'المنتج منشور.', en: 'The product is published.'),
  statusMeaningArchived(ar: 'المنتج مؤرشف.', en: 'The product is archived.'),
  lastUpdated(ar: 'آخر تحديث', en: 'Last updated'),
  missingRequiredTitle(ar: 'النواقص الإلزامية', en: 'Required missing items'),
  noReviewGaps(ar: 'لا توجد نواقص إلزامية.', en: 'There are no required gaps.'),
  optionSetNoEditor(ar: 'لا يوجد محرر لمجموعة الخيارات في هذه الصفحة حالياً.', en: 'There is currently no option-set editor on this page.'),
  requiredAttribute(ar: 'خاصية إلزامية', en: 'Required attribute'),
  requiredOptionSet(ar: 'مجموعة خيارات إلزامية', en: 'Required option set'),
  stepBasic(ar: 'البيانات الأساسية', en: 'Basic information'),
  stepClassification(ar: 'التصنيفات والنوع', en: 'Classification and type'),
  stepColors(ar: 'الألوان', en: 'Colors'),
  stepSizes(ar: 'المقاسات', en: 'Sizes'),
  stepVariants(ar: 'المتغيرات', en: 'Variants'),
  stepBarcodes(ar: 'الباركود وSKU', en: 'Barcodes and SKU'),
  stepImages(ar: 'الصور والإضافات', en: 'Images and additions'),
  stepReview(ar: 'المراجعة والنشر', en: 'Review'),
  stateBlocking(ar: 'مطلوب', en: 'Required'),
  stateOptionalMissing(ar: 'اختياري غير مضاف', en: 'Optional missing'),
  stateNotApplicable(ar: 'لا ينطبق', en: 'Not applicable'),
  stateNotStarted(ar: 'لم تبدأ', en: 'Not started'),
  stateComplete(ar: 'مكتملة', en: 'Complete'),
  stateUnknown(ar: 'غير معروف', en: 'Unknown'),
  stepsComplete(ar: '{complete} من {total} خطوات مكتملة', en: '{complete} of {total} steps complete'),
  advisoryGaps(ar: 'ملاحظات اختيارية', en: 'Advisory items'),
  advisoryNoVariants(ar: 'لا توجد متغيرات نشطة', en: 'No active variants'),
  advisoryNoBarcode(ar: 'متغيرات بلا باركود', en: 'Variants without barcode'),
  advisoryNoPrimaryImage(ar: 'لا توجد صورة أساسية', en: 'No primary image'),
  advisoryNoPrice(ar: 'متغيرات بلا سعر', en: 'Variants without a price'),
  itemName(ar: 'اسم المنتج', en: 'Product name'),
  itemProductType(ar: 'نوع المنتج', en: 'Product type'),
  itemPrimaryCategory(ar: 'التصنيف الأساسي', en: 'Primary category'),
  itemGenders(ar: 'الفئات المستهدفة', en: 'Target genders'),
  itemRequiredAttributes(ar: 'الخصائص الإلزامية', en: 'Required attributes'),
  itemColors(ar: 'الألوان', en: 'Colors'),
  itemSizes(ar: 'المقاسات', en: 'Sizes'),
  itemActiveVariants(ar: 'المتغيرات النشطة', en: 'Active variants'),
  itemVariantsWithoutBarcode(ar: 'متغيرات بلا باركود', en: 'Variants without barcode'),
  itemPrimaryImage(ar: 'الصورة الأساسية', en: 'Primary image'),
  itemVariantsWithoutPrice(ar: 'متغيرات بلا سعر', en: 'Variants without a price'),
  itemPublished(ar: 'حالة النشر', en: 'Publishing status');
  const ProductPublishKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.publish.$name';
}
