import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum DeferredExpenseKeys implements AppKey {
  newAccrual(ar: 'استحقاق جديد', en: 'New accrual'),
  search(
    ar: 'ابحث بالرقم أو التصنيف أو الملاحظة',
    en: 'Search ID, category or notes',
  ),
  document(ar: 'رقم المستند', en: 'Document ID'),
  status(ar: 'الحالة', en: 'Status'),
  outstanding(ar: 'غير مسدّد', en: 'Outstanding'),
  settled(ar: 'مسدّد', en: 'Settled'),

  title(ar: 'المصاريف المستحقة', en: 'Accrued expenses'),
  description(
    ar: 'ترحيل المصاريف الآجلة وتسديدها من الصناديق',
    en: 'Post accrued expenses and settle them from cash accounts',
  ),
  accrue(ar: 'ترحيل مصروف مستحق', en: 'Post accrued expense'),
  settle(ar: 'تسديد مصروف مستحق', en: 'Settle accrued expense'),
  expense(ar: 'المصروف المستحق', en: 'Accrued expense'),
  category(ar: 'فئة المصروف', en: 'Expense category'),
  date(ar: 'التاريخ المحاسبي', en: 'Accounting date'),
  amount(ar: 'المبلغ', en: 'Amount'),
  currency(ar: 'العملة', en: 'Currency'),
  notes(ar: 'وصف المصروف', en: 'Expense description'),
  cash(ar: 'الصندوق', en: 'Cash account'),
  remaining(ar: 'المتبقي', en: 'Outstanding'),
  noOpen(
    ar: 'لا توجد مصاريف مستحقة للتسديد في هذه الصفحة',
    en: 'No outstanding expenses on this page',
  ),
  noRecords(
    ar: 'لا توجد مصاريف مستحقة في هذا الفرع',
    en: 'No accrued expenses in this branch',
  ),
  previous(ar: 'الصفحة السابقة', en: 'Previous page'),
  next(ar: 'الصفحة التالية', en: 'Next page'),
  selectBranch(
    ar: 'اختر فرعاً من الشريط العلوي',
    en: 'Select a branch in the top bar',
  ),
  readyToPost(
    ar: 'تحقق من البيانات قبل إنشاء القيد المحاسبي.',
    en: 'Review the details before posting the journal entry.',
  ),
  confirmTarget(ar: 'ترحيل', en: 'Post'),
  posted(ar: 'تم الترحيل', en: 'Posted'),
  invalid(
    ar: 'أكمل الحقول وأدخل مبلغاً موجباً صالحاً.',
    en: 'Complete the fields and enter a valid positive amount.',
  );

  const DeferredExpenseKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'deferredExpense.$name';
}
