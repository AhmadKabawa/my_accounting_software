import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum FinanceMasterKeys implements AppKey {
  title(ar: 'فئات المصروفات وأسباب الدفع', en: 'Expense categories & payment reasons'),
  expenseCategories(ar: 'فئات المصروفات', en: 'Expense categories'),
  paymentReasons(ar: 'أسباب الدفع', en: 'Payment reasons'),
  add(ar: 'إضافة', en: 'Add'),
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
  duplicate(
    ar: 'الرمز مستخدم مسبقاً. اختر رمزاً آخر.',
    en: 'This code is already in use. Choose another.',
  ),
  invalid(ar: 'راجع الحقول المطلوبة والقيم المسموحة.', en: 'Check required fields and allowed values.'),
  invalidGl(ar: 'اختر حساباً فعالاً وقابلاً للترحيل.', en: 'Choose an active, postable GL account.'),
  search(ar: 'بحث بالاسم أو الرمز', en: 'Search by name or code'),
  empty(ar: 'لا توجد سجلات', en: 'No records'),
  emptyDescription(ar: 'أضف سجلاً أو غيّر البحث.', en: 'Add a record or change the search.'),
  noResults(ar: 'لا توجد نتائج', en: 'No results'),
  notSet(ar: 'غير محدد', en: 'Not set'),
  paymentTypeOptional(ar: 'نوع الدفع (اختياري)', en: 'Payment type (optional)'),
  glAccountActivePostable(ar: 'حساب أستاذ عام فعال وقابل للترحيل', en: 'Active, postable GL account'),
  noGlAccount(ar: 'بدون حساب أستاذ عام', en: 'No GL account');

  const FinanceMasterKeys({required this.ar, required this.en});

  @override
  final String ar;

  @override
  final String en;

  @override
  String get key => 'finance.categoriesReasons.${this.name}';
}
