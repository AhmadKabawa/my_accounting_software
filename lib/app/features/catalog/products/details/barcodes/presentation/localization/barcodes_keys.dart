import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductBarcodesKeys implements AppKey {
  barcodesTitle(ar: 'الباركود', en: 'Barcodes'),
  barcodesDescription(
    ar: 'إدارة باركودات متغيرات المنتج.',
    en: 'Manage product variant barcodes.',
  ),
  factorySource(ar: 'باركود المصنع', en: 'Factory barcode'),
  internalSource(ar: 'باركود المالك', en: 'Owner barcode'),
  factoryBarcodeLabel(ar: 'أدخل باركود المصنع', en: 'Enter factory barcode'),
  barcodeTypeLabel(ar: 'نوع الباركود', en: 'Barcode type'),
  addFactoryBarcode(ar: 'إضافة باركود مصنع', en: 'Add factory barcode'),
  generateInternalBarcode(ar: 'توليد باركود المالك', en: 'Generate owner barcode'),
  matrixCellLabel(ar: 'الباركود الأساسي', en: 'Primary barcode'),
  noColorAxis(ar: 'بدون لون', en: 'No color'),
  noSizeAxis(ar: 'بدون مقاس', en: 'No size'),
  matrixHelp(
    ar: 'اكتب الباركود الأساسي لكل متغير في خليته، أو استخدم «تطبيق على» للتوليد. الخلايا المعطلة تركيبات لا يوجد لها متغير؛ تُدار المتغيرات من تبويب المتغيرات.',
    en: 'Type each variant\'s primary barcode in its cell, or use Apply to generate. Disabled cells are combinations without a variant; variants are managed in the Variants tab.',
  ),
  invalidCheckDigit(
    ar: 'رقم التحقق (آخر خانة) في الباركود غير صحيح.',
    en: 'The barcode check digit (last digit) is not valid.',
  ),
  advancedBarcodes(
    ar: 'إدارة متقدمة: باركودات إضافية ونوع الباركود وإيقافه',
    en: 'Advanced: extra barcodes, barcode type and deactivation',
  ),
  noVariants(ar: 'لا توجد متغيرات لهذا المنتج بعد.', en: 'No variants exist for this product yet.'),
  noBarcodes(ar: 'لا توجد باركودات لهذا المتغير.', en: 'No barcodes exist for this variant.'),
  duplicateBarcode(ar: 'هذا الباركود مستخدم بالفعل.', en: 'This barcode is already in use.'),
  duplicateInternalBarcode(
    ar: 'يوجد باركود مالك فعال لهذا المتغير بالفعل.',
    en: 'An active owner barcode already exists for this variant.',
  ),
  retry(ar: 'إعادة المحاولة', en: 'Retry'),
  loadFailed(ar: 'تعذر تحميل باركودات المنتج.', en: 'Could not load product barcodes.'),
  deactivateBarcode(ar: 'إيقاف', en: 'Deactivate'),
  makePrimaryBarcode(ar: 'تعيين كأساسي', en: 'Make primary'),
  primaryBarcode(ar: 'الباركود الأساسي', en: 'Primary barcode'),
  inactiveBarcode(ar: 'متوقف', en: 'Inactive'),
  pendingGeneration(
    ar: 'سيُولّد الباركود عند الحفظ.',
    en: 'Barcode will be generated when saved.',
  ),
  invalidBarcode(ar: 'أدخل قيمة باركود صحيحة.', en: 'Enter a valid barcode value.');

  const ProductBarcodesKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.barcodes.$name';
}
