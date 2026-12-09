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
  listView(ar: 'قائمة الباركود', en: 'Barcode list'),
  matrixView(ar: 'المصفوفة (تجريبي)', en: 'Matrix (preview)'),
  matrixCellLabel(ar: 'الباركود الأساسي', en: 'Primary barcode'),
  noColorAxis(ar: 'بدون لون', en: 'No color'),
  noSizeAxis(ar: 'بدون مقاس', en: 'No size'),
  matrixPreviewNotice(
    ar: 'عرض تجريبي لمصفوفة اللون × المقاس: كل خلية تمثل متغيراً وتعرض باركوده الأساسي النشط. التعديلات محلية ولا تُحفظ ولا تطبق تحقق صيغ الباركود الكامل؛ الباركودات الإضافية تبقى في قائمة الباركود.',
    en: 'Color × size matrix preview: each cell represents a variant and shows its active primary barcode. Edits are local, are not saved, and do not apply full barcode-format validation; additional barcodes remain in the barcode list.',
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
