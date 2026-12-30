import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import '../domain/admin_models.dart';

enum AdminKeys implements AppKey {
  users(ar: 'المستخدمون', en: 'Users'),
  roles(ar: 'الأدوار والصلاحيات', en: 'Roles and permissions'),
  user(ar: 'المستخدم', en: 'User'),
  addUser(ar: 'مستخدم جديد', en: 'New user'),
  addRole(ar: 'دور جديد', en: 'New role'),
  editAccess(ar: 'تعديل الأدوار والفروع', en: 'Edit roles and branches'),
  editRole(ar: 'تعديل الدور', en: 'Edit role'),
  role(ar: 'الدور', en: 'Role'),
  branch(ar: 'الفرع', en: 'Branch'),
  branches(ar: 'الفروع', en: 'Branches'),
  name(ar: 'الاسم', en: 'Name'),
  username(ar: 'اسم المستخدم', en: 'Username'),
  code(ar: 'الرمز', en: 'Code'),
  email(ar: 'البريد الإلكتروني', en: 'Email'),
  phone(ar: 'الهاتف', en: 'Phone'),
  job(ar: 'المسمى الوظيفي', en: 'Job title'),
  home(ar: 'الفرع الأساسي', en: 'Home branch'),
  created(ar: 'تاريخ الإنشاء', en: 'Created'),
  lastLogin(ar: 'آخر دخول', en: 'Last sign-in'),
  active(ar: 'فعّال', en: 'Active'),
  inactive(ar: 'معطّل', en: 'Inactive'),
  system(ar: 'دور نظام', en: 'System role'),
  custom(ar: 'دور مخصص', en: 'Custom role'),
  status(ar: 'الحالة', en: 'Status'),
  description(ar: 'الوصف', en: 'Description'),
  permissions(ar: 'الصلاحيات', en: 'Permissions'),
  changedPermissions(
    ar: 'الصلاحيات المتغيّرة: {count}',
    en: 'Changed permissions: {count}',
  ),
  permissionSearch(ar: 'ابحث في الصلاحيات', en: 'Search permissions'),
  searchUsers(ar: 'ابحث باسم المستخدم أو الشخص', en: 'Search username or name'),
  searchRoles(ar: 'ابحث باسم الدور أو رمزه', en: 'Search role name or code'),
  emptyUsers(ar: 'لا مستخدمين', en: 'No users'),
  emptyRoles(ar: 'لا أدوار', en: 'No roles'),
  noResults(ar: 'لا نتائج مطابقة', en: 'No matching results'),
  account(ar: 'الحساب', en: 'Account'),
  summary(ar: 'المراجعة', en: 'Review'),
  create(ar: 'إنشاء الحساب', en: 'Create account'),
  next(ar: 'التالي', en: 'Next'),
  back(ar: 'السابق', en: 'Back'),
  reset(ar: 'إعادة تعيين كلمة المرور', en: 'Reset password'),
  resetConfirm(
    ar: 'إنشاء كلمة مؤقتة جديدة لهذا المستخدم؟',
    en: 'Create a new temporary password for this user?',
  ),
  enable(ar: 'تفعيل الحساب', en: 'Enable account'),
  disable(ar: 'تعطيل الحساب', en: 'Disable account'),
  statusConfirm(
    ar: 'هل تريد تغيير حالة حساب هذا المستخدم؟',
    en: 'Change this user\'s account status?',
  ),
  secret(ar: 'كلمة المرور المؤقتة', en: 'Temporary password'),
  secretHint(
    ar: 'انسخها الآن وسلّمها للمستخدم بطريقة آمنة. ستختفي بإغلاق هذه النافذة.',
    en: 'Copy it now and share it securely. Closing this window removes the password from view.',
  ),
  copy(ar: 'نسخ كلمة المرور', en: 'Copy password'),
  copied(ar: 'تم النسخ', en: 'Copied'),
  done(ar: 'تم', en: 'Done'),
  pos(ar: 'ربط بنقطة بيع', en: 'Assign a POS terminal'),
  grant(ar: 'منح حساب', en: 'Grant account'),
  linked(ar: 'له حساب', en: 'Has an account'),
  view(ar: 'عرض', en: 'View'),
  operate(ar: 'تشغيل', en: 'Operate'),
  mustChange(ar: 'تغيير كلمة المرور مطلوب', en: 'Password change required'),
  yes(ar: 'نعم', en: 'Yes'),
  no(ar: 'لا', en: 'No'),
  denied(
    ar: 'ليست لديك صلاحية لهذا الإجراء.',
    en: 'You do not have permission for this action.',
  ),
  missing(
    ar: 'السجل غير موجود أو غير متاح.',
    en: 'This record is missing or unavailable.',
  ),
  unavailable(
    ar: 'عقد الحفظ غير متاح على الخادم.',
    en: 'The server does not support this save operation.',
  ),
  conflict(
    ar: 'تغير السجل. أعد فتحه لمراجعة أحدث القيم قبل الحفظ.',
    en: 'The record changed. Reopen it and review the latest values before saving.',
  ),
  invalid(
    ar: 'تحقق من الاسم والأدوار والفروع. التشغيل يستلزم العرض.',
    en: 'Check the name, roles, and branches. Operation requires view access.',
  ),
  usernameTaken(
    ar: 'اسم المستخدم مستخدم مسبقاً.',
    en: 'This username is already taken.',
  ),
  badUsername(
    ar: 'من 3 إلى 32 حرفاً إنجليزياً صغيراً أو رقماً أو . _ -، ويبدأ بحرف أو رقم.',
    en: 'Use 3–32 lowercase letters, numbers, or . _ -, starting with a letter or number.',
  ),
  weakPassword(
    ar: 'رفض الخادم الكلمة المؤقتة.',
    en: 'The server rejected the temporary password.',
  ),
  uncertain(
    ar: 'تعذّر تأكيد نتيجة الطلب. تحقّق من الحساب قبل إعادة الطلب.',
    en: 'The request outcome could not be confirmed. Check the account before retrying.',
  ),
  flagFailed(
    ar: 'تغيرت كلمة المرور فعلاً، لكن تعذّر تأكيد إجراءات فرض تغييرها وإنهاء الجلسات بعد التعيين.',
    en: 'The password changed, but post-reset password-change enforcement and session revocation could not be confirmed.',
  ),
  failed(
    ar: 'تعذّر إكمال العملية.',
    en: 'The operation could not be completed.',
  ),
  lookup(ar: 'تحقّق من اسم المستخدم', en: 'Check username'),
  found(
    ar: 'الحساب موجود. قد تحتاج إلى إعادة تعيين كلمة المرور.',
    en: 'The account exists. You may need to reset its password.',
  ),
  notFoundYet(
    ar: 'لم يظهر الحساب بعد. قد يكون الطلب قيد التنفيذ.',
    en: 'The account is not visible yet. The request may still be running.',
  ),
  openUser(ar: 'فتح تفاصيل المستخدم', en: 'Open user details'),
  saved(ar: 'تم الحفظ', en: 'Saved'),
  roleSaveConfirm(
    ar: 'حفظ التغييرات في صلاحيات هذا الدور؟ تسري التغييرات عند الدخول التالي.',
    en: 'Save changes to this role\'s permissions? Changes take effect at the next sign-in.',
  ),
  protectedRole(
    ar: 'هذا الدور محمي من التعديل هنا.',
    en: 'This role is protected from editing here.',
  ),
  filter(ar: 'مسح الفلاتر', en: 'Clear filters');

  const AdminKeys({required this.ar, required this.en});
  @override
  final String ar, en;
  @override
  String get key => 'admin.${this.name}';

  static AdminKeys issue(Object? error) => switch (error) {
    AdminIssue.denied => denied,
    AdminIssue.missing => missing,
    AdminIssue.unavailable => unavailable,
    AdminIssue.conflict => conflict,
    AdminIssue.invalid => invalid,
    AdminIssue.usernameTaken => usernameTaken,
    AdminIssue.badUsername => badUsername,
    AdminIssue.weakPassword => weakPassword,
    AdminIssue.uncertain => uncertain,
    AdminIssue.flagFailed => flagFailed,
    _ => failed,
  };
}
