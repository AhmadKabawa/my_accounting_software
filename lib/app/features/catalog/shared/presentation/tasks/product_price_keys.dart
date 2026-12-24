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
  maxTargets(ar: 'اختر 500 متغير أو أقل', en: 'Select 500 variants or fewer'),
  current(ar: 'السعر الحالي: {value}', en: 'Current price: {value}'),
  noCurrent(ar: 'لا يوجد سعر حالي معروض', en: 'No current price to show'),
  preview(ar: 'معاينة السعر', en: 'Preview price'),
  previewUnavailable(ar: 'تعذرت معاينة كل المتغيرات', en: 'Preview incomplete'),
  previewVariant(ar: 'المتغير', en: 'Variant'),
  previewCurrent(ar: 'الحالي', en: 'Current'),
  previewRequested(ar: 'الجديد (المدخل)', en: 'New (entered)'),
  previewDifference(ar: 'الفرق', en: 'Difference'),
  previewNote(
    ar: 'الفرق عن السعر المدخل بعملة القائمة، وقد يختلف السعر النهائي بسبب التقريب الخادمي.',
    en: 'Difference from the entered price in list currency; server rounding may affect the final price.',
  ),
  apply(ar: 'تغيير السعر', en: 'Change price'),
  done(ar: 'تم تغيير السعر', en: 'Price changed'),
  confirmTitle(ar: 'تأكيد تغيير السعر', en: 'Confirm price change'),
  confirmBody(
    ar: 'السعر الجديد {amount} {currency}. عدد المتغيرات: {count}.',
    en: 'New price {amount} {currency}. Variants: {count}.',
  );

  const ProductPriceKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'catalog.productPrice.$name';
}
