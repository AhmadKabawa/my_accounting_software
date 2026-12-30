import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum AssignmentKeys implements AppKey {
  title(ar: 'ربط قوائم الأسعار', en: 'Assign price lists'),
  lists(ar: 'قوائم الأسعار المسموحة', en: 'Allowed price lists'),
  primary(ar: 'القائمة الافتراضية', en: 'Default price list'),
  terminal(ar: 'نقطة البيع', en: 'POS terminal'),
  retry(ar: 'إعادة القراءة', en: 'Reload'),
  none(ar: 'لا تتوفر قوائم أسعار', en: 'No price lists available'),
  noTerminals(
    ar: 'لا توجد نقاط بيع متاحة ضمن صلاحياتك لهذا الفرع',
    en: 'No terminals visible to you in this branch',
  ),
  partial(
    ar: 'لم يكتمل الحفظ. تظهر الآن الروابط الفعلية، راجعها قبل المحاولة مجدداً.',
    en: 'Save incomplete. Review the current server assignments before retrying.',
  );

  const AssignmentKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'assignment.$name';
}
