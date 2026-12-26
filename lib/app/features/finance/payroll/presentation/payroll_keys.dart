import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum PayrollKeys implements AppKey {
  search(ar: 'ابحث باسم الموظف أو رقمه', en: 'Search by employee name or ID'),
  salary(ar: 'الراتب', en: 'Salary'),
  paid(ar: 'المدفوع', en: 'Paid'),
  accruedCount(ar: 'الموظفون ذوو الاستحقاق', en: 'Employees with accruals'),
  outstandingCount(ar: 'الرواتب غير المسددة', en: 'Outstanding salaries'),
  notPosted(ar: 'بلا استحقاق', en: 'No accrual'),
  settled(ar: 'مسدّد', en: 'Settled'),
  outstanding(ar: 'متبقٍ', en: 'Outstanding'),
  status(ar: 'الحالة', en: 'Status'),
  details(ar: 'تفاصيل الموظف', en: 'Employee details'),
  totals(ar: 'مجاميع الرواتب حسب العملة', en: 'Salary totals by currency'),
  addEmployee(ar: 'إضافة موظف', en: 'Add employee'),
  employeeManagePermission(
    ar: 'إضافة موظف تتطلب صلاحيات إدارة الموظفين والأطراف.',
    en: 'Adding an employee requires HR and party management permissions.',
  ),
  title(ar: 'الرواتب', en: 'Payroll'),
  description(
    ar: 'ضبط الرواتب وترحيل الاستحقاق وتسديده',
    en: 'Set salary terms, post accruals and settle payroll',
  ),
  month(ar: 'شهر الراتب', en: 'Salary month'),
  employee(ar: 'الموظف', en: 'Employee'),
  noEmployees(
    ar: 'لا يوجد موظفون لهذا الفرع والشهر.',
    en: 'No employees for this branch and month.',
  ),
  branch(
    ar: 'اختر فرعاً من الشريط العلوي',
    en: 'Select a branch in the top bar',
  ),
  terms(ar: 'شروط الراتب', en: 'Salary terms'),
  noTerms(
    ar: 'لم تُضبط شروط الراتب لهذا الموظف.',
    en: 'Salary terms are missing for this employee.',
  ),
  dueDay(ar: 'يوم الاستحقاق من الشهر', en: 'Day of the month due'),
  dueDate(ar: 'تاريخ الاستحقاق', en: 'Due date'),
  amount(ar: 'المبلغ', en: 'Amount'),
  currency(ar: 'العملة', en: 'Currency'),
  accrual(ar: 'استحقاق الراتب', en: 'Salary accrual'),
  noAccrual(
    ar: 'لا يوجد استحقاق مرحّل لهذا الشهر.',
    en: 'No posted accrual for this month.',
  ),
  remaining(ar: 'المتبقي من الراتب', en: 'Salary outstanding'),
  account(ar: 'حساب الدفع', en: 'Paying account'),
  date(ar: 'تاريخ الحركة', en: 'Movement date'),
  advanceBalance(ar: 'المتبقي من السلفة', en: 'Available advance'),
  advanceChoice(ar: 'السلفة', en: 'Advance'),
  saveTerms(ar: 'حفظ شروط الراتب', en: 'Save salary terms'),
  accrue(ar: 'ترحيل استحقاق الشهر', en: 'Post monthly accrual'),
  pay(ar: 'تسديد راتب', en: 'Pay salary'),
  advance(ar: 'صرف سلفة', en: 'Issue advance'),
  apply(ar: 'تطبيق سلفة على الراتب', en: 'Apply advance to salary'),
  action(ar: 'العملية', en: 'Action'),
  confirm(
    ar: 'راجع البيانات قبل إنشاء قيد الرواتب.',
    en: 'Review the details before posting to payroll.',
  ),
  invalid(
    ar: 'أكمل الحقول وأدخل مبلغاً موجباً صالحاً.',
    en: 'Complete the fields and enter a valid positive amount.',
  );

  const PayrollKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'payroll.$name';
}
