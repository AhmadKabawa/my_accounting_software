import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum OrgPosKeys implements AppKey {
  title('نقاط البيع', 'POS terminals'),
  description(
    'تهيئة نقاط البيع وإسناد الكاشيرين',
    'Configure POS terminals and assign cashiers',
  ),
  cashiers('الكاشيرون', 'Cashiers'),
  add('نقطة بيع جديدة', 'New POS terminal'),
  edit('تعديل نقطة البيع', 'Edit POS terminal'),
  nameLabel('الاسم', 'Name'),
  code('الرمز', 'Code'),
  cashbox('الصندوق', 'Cashbox'),
  bank('الحساب البنكي الافتراضي', 'Default bank account'),
  warehouse('المستودع الافتراضي', 'Default warehouse'),
  terminal('نقطة البيع', 'POS terminal'),
  employee('الموظف', 'Employee'),
  username('اسم المستخدم', 'Username'),
  status('الحالة', 'Status'),
  active('نشطة', 'Active'),
  inactive('معطّلة', 'Inactive'),
  assigned('مسندون', 'Assigned'),
  unassigned('غير مسندين', 'Unassigned'),
  defaultTerminal('افتراضية', 'Default'),
  noAccount('بلا حساب مستخدم', 'No user account'),
  inactiveAccount('حساب معطّل', 'Inactive account'),
  missing('غير معيّن', 'Unassigned'),
  searchTerminals('ابحث بالاسم أو الرمز', 'Search by name or code'),
  searchCashiers(
    'ابحث بالموظف أو اسم المستخدم',
    'Search by employee or username',
  ),
  emptyTerminals(
    'لا توجد نقاط بيع في هذا الفرع',
    'No POS terminals in this branch',
  ),
  emptyCashiers(
    'لا توجد حسابات أو موظفون لهذا النطاق',
    'No accounts or employees in this scope',
  ),
  noResults('لا توجد نتائج مطابقة', 'No matching results'),
  retry('إعادة المحاولة', 'Retry'),
  selectTerminal(
    'اختر نقطة بيع لعرض الإسنادات',
    'Choose a terminal to see its assignments',
  ),
  chooseBranch(
    'اختر فرعاً يمكنك تشغيله لإدارة نقاط البيع',
    'Select a branch you can operate to manage its terminals',
  ),
  assign('إسناد', 'Assign'),
  remove('إلغاء الإسناد', 'Remove assignment'),
  makeDefault('تعيين كافتراضية', 'Set as default'),
  activate('تفعيل', 'Activate'),
  deactivate('تعطيل', 'Deactivate'),
  confirmStatus(
    'تأكيد تغيير حالة نقطة البيع',
    'Confirm the terminal status change',
  ),
  confirmAssignment(
    'تأكيد تغيير إسناد الكاشير',
    'Confirm the cashier assignment change',
  ),
  saved('تم حفظ نقطة البيع', 'POS terminal saved'),
  updated('تم حفظ التغيير', 'Change saved'),
  back('السابق', 'Back'),
  optionalCashier('إسناد أولي اختياري', 'Optional initial assignment'),
  cashboxSetup('إدارة الصناديق', 'Manage cashboxes');

  const OrgPosKeys(this.ar, this.en);
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'orgPos.$name';
}
