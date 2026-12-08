import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductBarcodesKeys implements AppKey {
  barcodesTitle(ar: 'الباركود', en: 'Barcodes'),
  barcodesDescription(
    ar: 'إدارة باركودات متغيرات المنتج.',
    en: 'Manage product variant barcodes.',
  ),
  duplicateBarcode(ar: 'هذا الباركود مستخدم بالفعل.', en: 'This barcode is already in use.'),
  duplicateInternalBarcode(
    ar: 'يوجد باركود داخلي فعال لهذا المتغير بالفعل.',
    en: 'An active internal barcode already exists for this variant.',
  );

  const ProductBarcodesKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.barcodes.$name';
}
