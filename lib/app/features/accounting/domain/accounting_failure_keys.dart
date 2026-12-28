import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum AccountingFailureKeys implements AppKey {
  duplicate('الرمز مستخدم مسبقاً', 'Code is already in use'),
  accountChanged('تغيّر الحساب. أعد فتحه من القائمة للمراجعة.', 'The account changed. Reopen it from the list to review.'),
  mappingChanged('تغيّر الربط المحاسبي. أعد فتحه للمراجعة.', 'The account mapping changed. Reopen it to review.'),
  invalid('تحقق من الحقول المطلوبة', 'Check the required fields'),
  invalidParent('اختر أباً تجميعياً فعالاً ومن النوع نفسه', 'Choose an active aggregate parent of the same type'),
  children('الحساب له أبناء ولا يمكن ترحيله', 'An account with children cannot be postable'),
  systemFields('حقول حساب النظام محمية', 'System account fields are protected'),
  movement('الحساب له حركة', 'The account has activity'),
  activeChildren('الحساب له أبناء فعّالون', 'The account has active children'),
  mapped('الحساب مرتبط بمفتاح', 'The account is mapped'),
  unknownMovement('لا يمكن التحقق من جميع الحركات', 'All account activity cannot be verified'),
  invalidMapping('اختر حساباً فعالاً قابلاً للترحيل', 'Choose an active postable account'),
  forbidden('لا تملك صلاحية هذه العملية', 'You do not have permission for this operation');

  const AccountingFailureKeys(this.ar, this.en);
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'accounting.failure.$name';
}
