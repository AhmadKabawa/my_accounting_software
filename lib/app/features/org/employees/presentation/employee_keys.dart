import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum EmployeeKeys implements AppKey {
  search(
    ar: 'ابحث بالاسم أو رمز الموظف',
    en: 'Search by name or employee code',
  ),
  title(ar: 'الموظفون', en: 'Employees'),
  description(
    ar: 'إدارة بيانات الموظفين للعمل والرواتب',
    en: 'Manage employees for work and payroll',
  ),
  add(ar: 'إضافة موظف', en: 'Add employee'),
  edit(ar: 'تعديل الموظف', en: 'Edit employee'),
  person(ar: 'الشخص', en: 'Person'),
  work(ar: 'العمل', en: 'Employment'),
  name(ar: 'الاسم', en: 'Name'),
  phone(ar: 'الهاتف', en: 'Phone'),
  existing(ar: 'ربط طرف موجود', en: 'Link existing party'),
  code(ar: 'رمز الموظف', en: 'Employee code'),
  job(ar: 'المسمى الوظيفي', en: 'Job title'),
  branch(ar: 'الفرع', en: 'Branch'),
  hireDate(ar: 'تاريخ التعيين', en: 'Hire date'),
  active(ar: 'فعال', en: 'Active'),
  inactive(ar: 'معطل', en: 'Inactive'),
  status(ar: 'الحالة', en: 'Status'),
  required(ar: 'هذا الحقل مطلوب', en: 'Required field'),
  tooLong(ar: 'النص أطول من الحد المسموح', en: 'Text exceeds maximum length'),
  missingPermissions(
    ar: 'إضافة الموظف وتعديله تتطلب صلاحيات إدارة الموظفين والأطراف وقراءتهما.',
    en: 'Adding and editing employees requires HR and party read and management permissions.',
  ),
  noBranch(
    ar: 'لا يوجد فرع مسموح بالتشغيل فيه.',
    en: 'No branch available for operation.',
  ),
  retainedParty(
    ar: 'تعذّر تأكيد تراجع إنشاء الطرف. ستستخدم إعادة المحاولة الطرف المحفوظ نفسه.',
    en: 'Party rollback could not be confirmed. Retry will reuse the saved party.',
  ),
  empty(ar: 'لا يوجد موظفون', en: 'No employees'),
  emptyDescription(
    ar: 'أضف موظفاً لبدء إدارة الرواتب.',
    en: 'Add an employee to start payroll.',
  ),
  noResults(ar: 'لا يوجد موظفون مطابقون', en: 'No matching employees'),
  clearFilters(
    ar: 'غيّر الفلتر لإظهار الموظفين.',
    en: 'Change the filter to see employees.',
  );

  const EmployeeKeys({required this.ar, required this.en});
  @override
  final String ar, en;
  @override
  String get key => 'employees.${this.name}';
}
