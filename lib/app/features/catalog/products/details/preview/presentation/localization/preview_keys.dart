import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductPreviewKeys implements AppKey {
  columnTitle(ar: 'معاينة المنتج', en: 'Product preview'),
  columnDescription(
    ar: 'ستظهر معاينة المنتج هنا بعد تنفيذ كتلة المعاينة.',
    en: 'The product preview will appear here when the preview block is implemented.',
  );

  const ProductPreviewKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.preview.$name';
}
