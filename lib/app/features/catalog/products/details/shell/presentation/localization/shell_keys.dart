import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductDetailsShellKeys implements AppKey {
  pageTitle(ar: 'تفاصيل المنتج', en: 'Product details'),
  pageDescription(
    ar: 'سيظهر إطار تفاصيل المنتج هنا بعد اكتمال خطوة الإطار.',
    en: 'The product details shell will be available when the shell step is implemented.',
  );

  const ProductDetailsShellKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.shell.$name';
}
