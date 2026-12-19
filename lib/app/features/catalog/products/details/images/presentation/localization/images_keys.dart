import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductImagesKeys implements AppKey {
  imagesTitle(ar: 'الصور', en: 'Images'),
  imagesDescription(
    ar: 'أضف الصور دفعة واحدة ثم وزّعها على المنتج وألوانه.',
    en: 'Add images in one batch, then assign them to the product or its colors.',
  ),
  batchDropTitle(
    ar: 'أضف صور المنتج دفعة واحدة',
    en: 'Add product images in one batch',
  ),
  batchDropHint(
    ar: 'اسحب عدة صور إلى هنا أو اخترها من جهازك',
    en: 'Drop multiple images here or choose them from your device',
  ),
  chooseImages(ar: 'اختيار الصور', en: 'Choose images'),
  queuedImages(ar: 'صور بانتظار التوزيع', en: 'Images waiting to be assigned'),
  assignTo(ar: 'تخصيص الصورة إلى', en: 'Assign image to'),
  wholeProduct(ar: 'المنتج بالكامل', en: 'Whole product'),
  addThisImage(ar: 'إضافة الصورة', en: 'Add image'),
  uploadFailed(
    ar: 'تعذر رفع هذه الصورة. يمكنك المحاولة مجدداً.',
    en: 'This image could not be uploaded. You can try again.',
  ),
  colorCoverage(ar: 'تغطية صور الألوان', en: 'Color image coverage'),
  colorHasImages(ar: 'لديه صور', en: 'Has images'),
  colorMissingImages(ar: 'لا توجد صور', en: 'No images yet'),
  imageCount(ar: 'عدد الصور', en: 'Image count'),
  productImagesTitle(ar: 'صور المنتج', en: 'Product images'),
  colorImagesTitle(ar: 'صور الألوان', en: 'Color images'),
  imageLabel(ar: 'صورة', en: 'Image'),
  uploadImage(ar: 'رفع صورة', en: 'Upload image'),
  replaceImage(ar: 'استبدال الصورة', en: 'Replace image'),
  removeImage(ar: 'حذف الصورة', en: 'Remove image'),
  dropHint(
    ar: 'اسحب الصورة هنا أو اضغط لاختيارها',
    en: 'Drop an image here or click to choose one',
  ),
  altText(ar: 'وصف الصورة', en: 'Image description'),
  setPrimary(ar: 'تعيين كرئيسية', en: 'Set as primary'),
  primaryRequired(
    ar: 'يجب تحديد صورة رئيسية واحدة لكل مجموعة صور.',
    en: 'Choose exactly one primary image in each image group.',
  ),
  primaryImage(ar: 'الصورة الرئيسية', en: 'Primary image'),
  moveUp(ar: 'تحريك لأعلى', en: 'Move up'),
  moveDown(ar: 'تحريك لأسفل', en: 'Move down'),
  typeFront(ar: 'أمامية', en: 'Front'),
  typeBack(ar: 'خلفية', en: 'Back'),
  typeDetail(ar: 'تفاصيل', en: 'Detail'),
  typeFabric(ar: 'قماش', en: 'Fabric'),
  typeOther(ar: 'أخرى', en: 'Other'),
  noProductImages(ar: 'لا توجد صور للمنتج بعد', en: 'No product images yet'),
  noColorImages(
    ar: 'لا توجد صور لهذا اللون بعد',
    en: 'No images for this color yet',
  ),
  noSavedColors(ar: 'لا توجد ألوان محفوظة', en: 'No saved colors'),
  saveProductFirst(
    ar: 'احفظ المنتج أولاً لإضافة صور لهذا اللون.',
    en: 'Save the product first to add images for this color.',
  ),
  saveColorsFirst(
    ar: 'احفظ الألوان أولاً لإضافة صور',
    en: 'Save the colors first to add images.',
  ),
  loadFailed(ar: 'تعذّر تحميل الصور.', en: 'Images could not be loaded.'),
  retry(ar: 'إعادة المحاولة', en: 'Retry'),
  cleanupFailed(
    ar: 'تعذّر تنظيف ملف صورة غير محفوظ. أعد المحاولة.',
    en: 'An unreferenced image could not be cleaned up. Retry.',
  ),
  retryCleanup(ar: 'إعادة تنظيف الملفات', en: 'Retry file cleanup');

  const ProductImagesKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.images.$name';
}
