import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum LedgerFailureKeys implements AppKey {
  closedPeriod('الفترة المحاسبية غير مفتوحة', 'The fiscal period is not open'),
  invalidState('الحالة المحاسبية لا تسمح بالإجراء', 'The accounting state does not allow this action'),
  forbidden('لا تملك صلاحية هذا الإجراء', 'You do not have permission for this action'),
  conflict('تغيّرت حالة الفترة؛ أُعيد تحميلها', 'The period changed; it has been refreshed'),
  ambiguous('تعذّر تأكيد نتيجة العكس؛ تحقق من القيد العكسي قبل المحاولة مجدداً', 'The reversal outcome could not be confirmed; check the reversing entry before trying again'),
  scope('لا يمكن التحقق من كامل نطاق القيود', 'The full journal scope cannot be verified'),
  invalidYear('أدخل سنة ميلادية صحيحة', 'Enter a valid calendar year'),
  reasonRequired('أدخل سبب العكس', 'Enter a reversal reason');

  const LedgerFailureKeys(this.ar, this.en);
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'accounting.ledger.failure.$name';
}
