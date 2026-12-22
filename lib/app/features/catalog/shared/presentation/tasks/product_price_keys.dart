import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductPriceKeys implements AppKey {
  list(ar: 'قائمة الأسعار', en: 'Price list'),
  amount(ar: 'السعر', en: 'Price'),
  noLists(ar: 'لا توجد قوائم أسعار مسموحة', en: 'No permitted price lists'),
  currency(ar: 'عملة القائمة: {code}', en: 'List currency: {code}'),
  loadCurrency(ar: 'تحقق من عملة القائمة', en: 'Resolve list currency'),
  unresolved(
    ar: 'لم تُحدّد عملة القائمة بعد',
    en: 'List currency not resolved',
  ),
  maxTargets(ar: 'اختر 500 متغير أو أقل', en: 'Select 500 variants or fewer');

  const ProductPriceKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'catalog.productPrice.$name';
}
