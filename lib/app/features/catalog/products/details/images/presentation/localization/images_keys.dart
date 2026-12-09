import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductImagesKeys implements AppKey {
  imagesTitle(ar: 'الصور', en: 'Images'),
  imagesDescription(ar: 'صور المنتج وصور ألوانه.', en: 'Product and color images.'),
  productImagesTitle(ar: 'صور المنتج', en: 'Product images'),
  colorImagesTitle(ar: 'صور الألوان', en: 'Color images'),
  imageLabel(ar: 'صورة', en: 'Image'),
  uploadImage(ar: 'رفع صورة', en: 'Upload image'),
  replaceImage(ar: 'استبدال الصورة', en: 'Replace image'),
  removeImage(ar: 'حذف الصورة', en: 'Remove image'),
  dropHint(ar: 'اسحب الصورة هنا أو اضغط لاختيارها', en: 'Drop an image here or click to choose one'),
  altText(ar: 'وصف الصورة', en: 'Image description'),
  setPrimary(ar: 'تعيين كرئيسية', en: 'Set as primary'),
  primaryRequired(ar: 'يجب تحديد صورة رئيسية واحدة لكل مجموعة صور.', en: 'Choose exactly one primary image in each image group.'),
  primaryImage(ar: 'الصورة الرئيسية', en: 'Primary image'),
  moveUp(ar: 'تحريك لأعلى', en: 'Move up'),
  moveDown(ar: 'تحريك لأسفل', en: 'Move down'),
  typeFront(ar: 'أمامية', en: 'Front'),
  typeBack(ar: 'خلفية', en: 'Back'),
  typeDetail(ar: 'تفاصيل', en: 'Detail'),
  typeFabric(ar: 'قماش', en: 'Fabric'),
  typeOther(ar: 'أخرى', en: 'Other'),
  noProductImages(ar: 'لا توجد صور للمنتج بعد', en: 'No product images yet'),
  noColorImages(ar: 'لا توجد صور لهذا اللون بعد', en: 'No images for this color yet'),
  noSavedColors(ar: 'لا توجد ألوان محفوظة', en: 'No saved colors'),
  saveProductFirst(ar: 'احفظ المنتج أولاً لإضافة صور لهذا اللون.', en: 'Save the product first to add images for this color.'),
  loadFailed(ar: 'تعذّر تحميل الصور.', en: 'Images could not be loaded.'),
  retry(ar: 'إعادة المحاولة', en: 'Retry'),
  cleanupFailed(ar: 'تعذّر تنظيف ملف صورة غير محفوظ. أعد المحاولة.', en: 'An unreferenced image could not be cleaned up. Retry.'),
  retryCleanup(ar: 'إعادة تنظيف الملفات', en: 'Retry file cleanup');

  const ProductImagesKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.images.$name';
}
