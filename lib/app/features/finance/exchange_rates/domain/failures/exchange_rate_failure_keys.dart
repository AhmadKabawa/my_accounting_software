import 'package:accounting_software/app/core/localization/translations/app_key.dart';
enum ExchangeRateFailureKeys implements AppKey {
 duplicate(ar:'يوجد سعر مسجل لهذا الزوج في التاريخ نفسه',en:'A rate already exists for this currency pair on this date'),
 invalidCurrency(ar:'إحدى العملتين غير صالحة',en:'One of the selected currencies is invalid'),
 schemaOutdated(ar:'تحتاج قاعدة البيانات إلى تطبيق Migration 08 لدعم أسعار الصرف',en:'The database needs Migration 08 to support exchange rates'),
 immutable(ar:'أسعار الصرف سجلات تاريخية؛ لا يمكن تعديلها أو حذفها',en:'Exchange rates are historical records and cannot be edited or deleted');
 const ExchangeRateFailureKeys({required this.ar,required this.en});@override final String ar;@override final String en;@override String get key=>'finance.exchangeRates.failure.$name';
}