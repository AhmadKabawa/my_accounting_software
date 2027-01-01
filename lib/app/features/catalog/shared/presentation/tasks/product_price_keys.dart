import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductPriceKeys implements AppKey {
  history(ar: 'سجل تغييرات الأسعار', en: 'Price history'),
  noHistory(ar: 'لا توجد تغييرات مسجلة', en: 'No price changes recorded'),
  more(ar: 'عرض تغييرات أقدم', en: 'Show older changes'),
  roundsToZero(ar: 'أصبح السعر صفراً بعد التقريب. راجع المبلغ.', en: 'Price rounds to zero. Review the amount.'),
  change(ar: '{time} · {variant} · {list} · من {old} إلى {new} · {actor}',
    en: '{time} · {variant} · {list} · from {old} to {new} · {actor}'),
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
  previewRequested(ar: 'السعر المقترح', en: 'Proposed price'),
  previewDifference(ar: 'الفرق', en: 'Difference'),
  previewNote(
    ar: 'معاينة الخادم بعملة القائمة عند الطلب. قد يتغير سعر الصرف عند الحفظ.',
    en: 'Server preview in the list currency. Exchange rates may change before saving.',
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
