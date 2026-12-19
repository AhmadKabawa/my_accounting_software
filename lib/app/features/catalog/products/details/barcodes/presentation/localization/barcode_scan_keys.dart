import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum BarcodeScanKeys implements AppKey {
  scanToggle(ar: 'مسح', en: 'Scan'),
  searchMode(ar: 'بحث', en: 'Search'),
  addMode(ar: 'إضافة', en: 'Add'),
  currentVariant(ar: 'المتغير الحالي: {sku}', en: 'Current variant: {sku}'),
  foundHere(
    ar: 'باركود المتغير {sku} موجود ضمن هذا المنتج.',
    en: 'Barcode for variant {sku} belongs to this product.',
  ),
  foundElsewhere(
    ar: 'باركود المتغير {sku} مرتبط بمنتج آخر.',
    en: 'Barcode for variant {sku} belongs to another product.',
  ),
  notFound(
    ar: 'لم يُعثر على باركود مطابق.',
    en: 'No matching barcode was found.',
  ),
  openProduct(ar: 'فتح المنتج', en: 'Open product'),
  skip(ar: 'تخطي المتغير', en: 'Skip variant'),
  assigned(
    ar: 'تم إسناد الباركود بنجاح.',
    en: 'Barcode assigned successfully.',
  ),
  duplicate(
    ar: 'هذا الباركود موجود بالفعل.',
    en: 'This barcode already exists.',
  ),
  invalidCheckDigit(
    ar: 'رقم التحقق للباركود غير صحيح.',
    en: 'Barcode check digit is invalid.',
  ),
  readOnly(
    ar: 'لا تملك صلاحية إضافة باركود.',
    en: 'You do not have permission to add barcodes.',
  ),
  sessionDone(
    ar: 'اكتملت المتغيرات التي تحتاج إلى باركود.',
    en: 'All variants needing a barcode are complete.',
  ),
  scanFailed(
    ar: 'تعذر البحث عن مالك الباركود.',
    en: 'Could not resolve barcode ownership.',
  );

  const BarcodeScanKeys({required this.ar, required this.en});

  @override
  final String ar;
  @override
  final String en;

  @override
  String get key => 'cat02.barcode_scan.$name';
}
