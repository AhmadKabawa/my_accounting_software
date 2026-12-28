import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum OrgPosFailureKey implements AppKey {
  openShift(
    'ORG_POS_OPEN_SHIFT',
    'أغلق الوردية المفتوحة قبل هذا الإجراء.',
    'Close the open shift before this action.',
  ),
  cashbox(
    'ORG_POS_CASHBOX',
    'اختر صندوقاً نشطاً لهذا الفرع وله حساب نقدي قابل للاستخدام.',
    'Choose an active branch cashbox with an eligible cash account.',
  ),
  warehouse(
    'ORG_POS_WAREHOUSE',
    'اختر مستودعاً نشطاً وقابلاً للبيع من الفرع.',
    'Choose an active sellable warehouse from this branch.',
  ),
  bank(
    'ORG_POS_BANK',
    'اختر حساباً بنكياً نشطاً من الفرع أو حساباً عاماً.',
    'Choose an active branch or shared bank account.',
  ),
  defaultOutsideScope(
    'ORG_POS_DEFAULT_SCOPE',
    'النقطة الافتراضية الحالية خارج نطاق إدارتك.',
    'The current default terminal is outside your management scope.',
  ),
  defaultConflict(
    'ORG_POS_DEFAULT_CONFLICT',
    'تغيّرت النقطة الافتراضية أثناء الحفظ. حدّث القائمة وأعد المحاولة.',
    'The default terminal changed during save. Refresh the list and try again.',
  ),
  selfAssignment(
    'ORG_POS_SELF',
    'يجب أن يغيّر إسنادك مدير آخر.',
    'Another administrator must change your assignment.',
  ),
  ineligible(
    'ORG_POS_INELIGIBLE',
    'الحساب أو نقطة البيع غير مؤهل للإسناد.',
    'The account or terminal is ineligible for assignment.',
  ),
  duplicateCode(
    'ORG_POS_DUPLICATE_CODE',
    'رمز نقطة البيع مستخدم.',
    'The terminal code is already in use.',
  );

  const OrgPosFailureKey(this.detail, this.ar, this.en);
  final String detail;
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'orgPosError.$name';
}
