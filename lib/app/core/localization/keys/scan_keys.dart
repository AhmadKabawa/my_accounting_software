import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ScanKeys implements AppKey {
  scanInput(ar: 'امسح الباركود أو أدخله', en: 'Scan or enter a barcode'),
  scanWithCamera(ar: 'المسح بالكاميرا', en: 'Scan with camera'),
  barcodeOn(ar: 'قراءة الباركود: مفعّلة', en: 'Barcode reading: on'),
  barcodeOff(ar: 'قراءة الباركود: متوقفة', en: 'Barcode reading: off'),
  openCamera(ar: 'فتح الكاميرا', en: 'Open camera'),
  closeCamera(ar: 'إغلاق الكاميرا', en: 'Close camera'),
  repeatLast(ar: 'إضافة نفس الرمز مرة أخرى', en: 'Add the same code again'),
  lastRead(ar: 'آخر قراءة: {code}', en: 'Last read: {code}'),
  cameraError(
    ar: 'تعذر تشغيل الكاميرا. تحقق من الإذن.',
    en: 'Camera unavailable. Check the permission.',
  );

  const ScanKeys({required this.ar, required this.en});

  @override
  final String ar;
  @override
  final String en;

  @override
  String get key => 'core.scan.$name';
}
