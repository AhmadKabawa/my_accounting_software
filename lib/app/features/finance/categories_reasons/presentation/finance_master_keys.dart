import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_failure_keys.dart';

enum FinanceMasterKeys implements AppKey {
  title(
    ar: 'فئات المصروفات وأسباب الدفع',
    en: 'Expense categories & payment reasons',
  ),
  expenseCategories(ar: 'فئات المصروفات', en: 'Expense categories'),
  paymentReasons(ar: 'أسباب الدفع', en: 'Payment reasons'),
  add(ar: 'إضافة', en: 'Add'),
  addCategory(ar: 'إضافة فئة', en: 'Add category'),
  addReason(ar: 'إضافة سبب', en: 'Add reason'),
  searchCategories(ar: 'بحث في الفئات', en: 'Search categories'),
  searchReasons(ar: 'بحث في الأسباب', en: 'Search reasons'),
  total(ar: 'الإجمالي', en: 'Total'),
  status(ar: 'الحالة', en: 'Status'),
  edit(ar: 'تعديل', en: 'Edit'),
  name(ar: 'الاسم', en: 'Name'),
  code(ar: 'الرمز', en: 'Code'),
  glAccount(ar: 'حساب الأستاذ العام', en: 'GL account'),
  appliesTo(ar: 'ينطبق على', en: 'Applies to'),
  paymentType(ar: 'نوع الدفع', en: 'Payment type'),
  active(ar: 'فعال', en: 'Active'),
  inactive(ar: 'معطل', en: 'Inactive'),
  activate(ar: 'تفعيل', en: 'Activate'),
  deactivate(ar: 'تعطيل', en: 'Deactivate'),
  confirmStatus(
    ar: 'سيؤثر التغيير على الاختيارات الجديدة فقط؛ لن تُحذف السجلات.',
    en: 'This affects new selections only; records are not deleted.',
  ),
  changed(ar: 'تم تحديث الحالة', en: 'Status updated'),
  delete(ar: 'حذف', en: 'Delete'),
  deleteUnavailable(
    ar: 'لا تتوفر آلية حذف آمنة لهذا السجل.',
    en: 'No safe delete operation is available for this record.',
  ),
  readOnly(
    ar: 'لا تملك صلاحية التعديل.',
    en: 'You do not have permission to change this record.',
  ),
  search(ar: 'بحث بالاسم أو الرمز', en: 'Search by name or code'),
  empty(ar: 'لا توجد سجلات', en: 'No records'),
  emptyDescription(
    ar: 'أضف سجلاً أو غيّر البحث.',
    en: 'Add a record or change the search.',
  ),
  noResults(ar: 'لا توجد نتائج', en: 'No results'),
  notSet(ar: 'غير محدد', en: 'Not set'),
  paymentTypeOptional(ar: 'نوع الدفع (اختياري)', en: 'Payment type (optional)'),
  glAccountActivePostable(
    ar: 'حساب أستاذ عام فعال وقابل للترحيل',
    en: 'Active, postable GL account',
  ),
  noGlAccount(ar: 'بدون حساب أستاذ عام', en: 'No GL account'),
  payment(ar: 'دفع', en: 'Payment'),
  expense(ar: 'مصروف', en: 'Expense'),
  adjustment(ar: 'تسوية', en: 'Adjustment'),
  supplierPayment(ar: 'دفع لمورد', en: 'Supplier payment'),
  customerReceipt(ar: 'قبض من عميل', en: 'Customer receipt'),
  employeePayment(ar: 'دفع لموظف', en: 'Employee payment'),
  ownerWithdrawal(ar: 'سحب المالك', en: 'Owner withdrawal'),
  ownerContribution(ar: 'مساهمة المالك', en: 'Owner contribution'),
  refund(ar: 'استرداد', en: 'Refund'),
  unknownValue(ar: 'قيمة غير معروفة', en: 'Unknown value');

  static const duplicate = FinanceMasterFailureKeys.duplicate;
  static const invalid = FinanceMasterFailureKeys.invalid;
  static const invalidGl = FinanceMasterFailureKeys.invalidGl;

  const FinanceMasterKeys({required this.ar, required this.en});

  @override
  final String ar;

  @override
  final String en;

  @override
  String get key => 'finance.categoriesReasons.${this.name}';
}

AppKey financeMasterValueKey(String? value) => switch (value) {
  null => FinanceMasterKeys.notSet,
  'PAYMENT' => FinanceMasterKeys.payment,
  'EXPENSE' => FinanceMasterKeys.expense,
  'ADJUSTMENT' => FinanceMasterKeys.adjustment,
  'SUPPLIER_PAYMENT' => FinanceMasterKeys.supplierPayment,
  'CUSTOMER_RECEIPT' => FinanceMasterKeys.customerReceipt,
  'EMPLOYEE_PAYMENT' => FinanceMasterKeys.employeePayment,
  'OWNER_WITHDRAWAL' => FinanceMasterKeys.ownerWithdrawal,
  'OWNER_CONTRIBUTION' => FinanceMasterKeys.ownerContribution,
  'REFUND' => FinanceMasterKeys.refund,
  _ => FinanceMasterKeys.unknownValue,
};
