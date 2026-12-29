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
    ar: 'تتطلب إدارة الموظفين صلاحية إدارة الموظفين وقراءة الأطراف؛ إنشاء شخص أو تعديله يتطلب إدارة الأطراف.',
    en: 'Employee management requires HR management and party read; creating or editing a person requires party management.',
  ),
  noBranch(
    ar: 'لا يوجد فرع مسموح بالتشغيل فيه.',
    en: 'No branch available for operation.',
  ),
  retainedParty(
    ar: 'تعذّر تأكيد استعادة بيانات الطرف بعد التعديل. راجع السجل قبل إعادة المحاولة.',
    en: 'Restoring party data after edit could not be confirmed. Review the record before retrying.',
  ),
  linkRequired(
    ar: 'اختر شخصاً موجوداً؛ إنشاء شخص جديد يتطلب صلاحية إدارة الأطراف.',
    en: 'Select an existing person; creating a new one requires party management permission.',
  ),
  invalidRequest(
    ar: 'بيانات طلب إنشاء الموظف غير صالحة.',
    en: 'Invalid employee creation request.',
  ),
  requestConflict(
    ar: 'تغيّر طلب الإنشاء. أعد المحاولة بالبيانات الأصلية أو راجع قائمة الموظفين.',
    en: 'The creation request changed. Retry with the original values or review the employee list.',
  ),
  partyIneligible(
    ar: 'الشخص غير مؤهل للربط بموظف.',
    en: 'This person is not eligible for an employee link.',
  ),
  duplicate(
    ar: 'رمز الموظف أو الشخص مستخدم مسبقاً.',
    en: 'Employee code or person is already in use.',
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
