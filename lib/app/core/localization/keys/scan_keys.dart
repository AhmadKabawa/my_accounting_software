import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ScanKeys implements AppKey {
  scanInput(ar: 'امسح الباركود أو أدخله', en: 'Scan or enter a barcode'),
  scanWithCamera(ar: 'المسح بالكاميرا', en: 'Scan with camera');

  const ScanKeys({required this.ar, required this.en});

  @override
  final String ar;
  @override
  final String en;

  @override
  String get key => 'core.scan.$name';
}
