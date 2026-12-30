import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum AuditKeys implements AppKey {
  title(ar: 'سجل التدقيق', en: 'Audit log'),
  description(
    ar: 'تغييرات البيانات وعمليات المستخدمين',
    en: 'Data changes and user activity',
  ),
  number(ar: 'الرقم والكيان', en: 'Record and entity'),
  kind(ar: 'العملية', en: 'Action'),
  date(ar: 'وقت العملية', en: 'Event time'),
  value(ar: 'المستخدم', en: 'User'),
  user(ar: 'معرّف المستخدم (UUID)', en: 'User ID (UUID)'),
  entity(ar: 'نوع الكيان', en: 'Entity type'),
  reason(ar: 'السبب', en: 'Reason'),
  search(ar: 'بحث بمعرّف الكيان', en: 'Search entity IDs'),
  all(ar: 'الكل', en: 'All'),
  empty(ar: 'لا توجد أحداث مطابقة', en: 'No matching events'),
  create(ar: 'إنشاء', en: 'Create'),
  update(ar: 'تعديل', en: 'Update'),
  remove(ar: 'حذف', en: 'Delete'),
  post(ar: 'ترحيل', en: 'Post'),
  cancel(ar: 'إلغاء', en: 'Cancel'),
  approve(ar: 'اعتماد', en: 'Approve'),
  login(ar: 'تسجيل دخول', en: 'Login'),
  rate(ar: 'تغيير سعر الصرف', en: 'Rate change'),
  overrideAction(ar: 'تجاوز يدوي', en: 'Manual override'),
  before(ar: 'قبل', en: 'Before'),
  after(ar: 'بعد', en: 'After'),
  close(ar: 'إغلاق', en: 'Close'),
  noChanges(ar: 'لا توجد تغييرات في الحقول', en: 'No field changes'),
  filter(ar: 'تطبيق', en: 'Apply');

  const AuditKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  static const actions = {
    'CREATE': create,
    'UPDATE': update,
    'DELETE': remove,
    'POST': post,
    'CANCEL': cancel,
    'APPROVE': approve,
    'LOGIN': login,
    'RATE_CHANGE': rate,
    'MANUAL_OVERRIDE': overrideAction,
  };
  static AuditKeys kindLabel(String code) => actions[code] ?? kind;
  @override
  String get key => 'audit.$name';
}
