import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductAttributesKeys implements AppKey {
  attributesTitle(ar: 'خصائص المنتج', en: 'Product attributes'),
  attributesDescription(
    ar: 'قيم الخصائص المعرفة لنوع المنتج.',
    en: 'Values for attributes defined by the product type.',
  ),
  requiredValue(ar: 'هذه القيمة إلزامية.', en: 'This value is required.'),
  invalidNumber(ar: 'أدخل رقماً صالحاً لهذه الخاصية.', en: 'Enter a valid number for this attribute.'),
  invalidDate(ar: 'أدخل تاريخاً صالحاً بصيغة سنة-شهر-يوم.', en: 'Enter a valid date in YYYY-MM-DD format.'),
  invalidJson(ar: 'أدخل قيمة JSON صحيحة.', en: 'Enter valid JSON. '),
  attributeCountFailed(ar: 'تعذر تحديد عدد قيم الخصائص التي ستتأثر. لم يتم تغيير النوع؛ أعد المحاولة.', en: 'Could not determine how many attribute values would be affected. The type was not changed; retry.'),
  loadFailed(ar: 'تعذر تحميل الخصائص.', en: 'Could not load attributes.');

  const ProductAttributesKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.attributes.$name';
}
