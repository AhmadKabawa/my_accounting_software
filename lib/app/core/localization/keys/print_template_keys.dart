import '../translations/app_key.dart';

enum PrintTemplateKeys implements AppKey {
  label50x30(ar: 'ملصق 50 × 30', en: 'Label 50 × 30'),
  priceTag70x50(ar: 'بطاقة سعر 70 × 50', en: 'Price tag 70 × 50'),
  sheetA4(ar: 'ورقة A4', en: 'A4 sheet');

  const PrintTemplateKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'print.template.$name';
}