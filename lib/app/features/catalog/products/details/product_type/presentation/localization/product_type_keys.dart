import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductTypeKeys implements AppKey {
  tabTitle(ar: 'نوع المنتج', en: 'Product type'),
  tabDescription(
    ar: 'تحديد نوع المنتج الذي يحدد خصائصه ومواصفاته.',
    en: 'Choose the product type that defines its attributes and specifications.',
  );

  const ProductTypeKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.productType.$name';
}
