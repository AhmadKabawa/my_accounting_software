import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductQuantityKeys implements AppKey {
  sameValue(ar: 'نفس القيمة للمحدد', en: 'Same value for selected'),
  count(ar: 'الكمية المعدودة', en: 'Counted quantity'),
  invalid(ar: 'أدخل كمية غير سالبة', en: 'Enter a nonnegative quantity'),
  unavailable(
    ar: 'تسجيل الجرد غير متاح حتى اعتماد عقد المخزون',
    en: 'Counting is unavailable until the inventory contract is verified',
  );

  const ProductQuantityKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'catalog.productQuantity.$name';
}
