import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum CurrencyFailureKeys implements AppKey {
  duplicateCode(
    ar: 'رمز العملة مستخدم مسبقاً',
    en: 'Currency code already exists',
  ),
  invalidCountry(
    ar: 'بلد الإصدار غير موجود أو لم يعد صالحاً',
    en: 'The issuing country does not exist or is no longer valid',
  ),
  activePriceListUse(
    ar: 'لا يمكن إيقاف العملة لأنها مستخدمة في قائمة أسعار فعّالة',
    en: 'An active price list uses this currency',
  ),
  baseCannotDeactivate(
    ar: 'لا يمكن إيقاف العملة الأساسية',
    en: 'The base currency cannot be deactivated',
  ),
  schemaOutdated(
    ar: 'بنية قاعدة البيانات لا تطابق إصدار التطبيق',
    en: 'The database schema does not match this app version',
  ),
  noDelete(
    ar: 'لا يمكن حذف العملات؛ أوقف العملة بدلاً من ذلك',
    en: 'Currencies cannot be deleted; deactivate instead',
  );

  const CurrencyFailureKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'finance.currencies.failure.$name';
}
