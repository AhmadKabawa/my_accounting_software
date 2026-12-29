import 'package:accounting_software/app/core/localization/translations/app_key.dart';

/// Stable translated failure codes shared by Attributes Data and Presentation.
enum AttributeFailureKeys implements AppKey {
  constraintViolation(
    ar: 'نوع الخاصية أو الارتباط غير صالح',
    en: 'Attribute type or relationship is invalid',
  ),
  erp27(
    ar: 'الخاصية موقوفة ولا تقبل قيماً جديدة',
    en: 'Inactive attribute cannot accept new values',
  ),
  erp28(
    ar: 'تعذر تنفيذ العملية بسبب قاعدة أعمال',
    en: 'Operation rejected by a business rule',
  ),
  duplicateCode(
    ar: 'رمز الخاصية مستخدم مسبقاً',
    en: 'Attribute code already exists',
  ),
  inUse(
    ar: 'الخاصية مستخدمة ولا يمكن تغيير نوعها أو حذفها',
    en: 'Attribute is in use and cannot be changed or deleted',
  );

  const AttributeFailureKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'attributes.$name';
}
