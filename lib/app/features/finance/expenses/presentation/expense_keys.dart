import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ExpenseKeys implements AppKey {
  unreviewed(ar: 'مرحّل بلا مراجعة', en: 'Posted without review'),
  title(ar: 'المصروفات', en: 'Expenses'),
  description(
    ar: 'تسجيل المصروفات الفورية وترحيلها',
    en: 'Record and post immediate expenses',
  ),
  add(ar: 'إضافة مصروف', en: 'Add expense'),
  shiftChanged(
    ar: 'تغيّرت الوردية أو حسابها النقدي. افتح إجراء المصروف من الوردية الحالية.',
    en: 'The shift or its cash account changed. Open the expense from the current shift.',
  ),
  shiftNoCashAccount(
    ar: 'لا يوجد حساب نقدي مؤهل في صندوق الوردية.',
    en: 'The shift drawer has no eligible cash account.',
  ),
  shiftAmbiguousCash(
    ar: 'لا يمكن تحديد حساب نقدي واحد لصندوق الوردية.',
    en: 'A single cash account could not be selected for this shift drawer.',
  ),
  shiftServiceUnavailable(
    ar: 'خدمة تسجيل مصروف الوردية غير متاحة.',
    en: 'The shift expense service is unavailable.',
  ),
  confirmShiftDebit(
    ar: 'سيُخصم {amount} من {account} في فرع {branch}.',
    en: '{amount} will be deducted from {account} in {branch}.',
  ),
  generalExpense(ar: 'مصروف عام', en: 'General expense'),
  generalExpenseHint(
    ar: 'اختر التصنيف داخل نموذج المصروف',
    en: 'Choose the category in the expense form',
  ),
  otherCategory(ar: 'تصنيف آخر', en: 'Other category'),
  otherCategoryHint(
    ar: 'اختر من كل تصنيفات المصروفات المتاحة.',
    en: 'Choose from all available expense categories.',
  ),
  quickCategoryTitle(ar: '{category}', en: '{category}'),
  quickCategoryHint(
    ar: 'ابدأ مصروفاً بهذا التصنيف',
    en: 'Start an expense in this category',
  ),
  payrollShortcut(ar: 'راتب موظف', en: 'Employee salary'),
  payrollShortcutHint(
    ar: 'افتح الرواتب لتسجيل حركة راتب',
    en: 'Open payroll to record a salary movement',
  ),
  supplierPaymentShortcut(ar: 'دفعة لمورد', en: 'Supplier payment'),
  supplierPaymentShortcutHint(
    ar: 'افتح سند دفعة مورد',
    en: 'Open a supplier payment voucher',
  ),
  detail(ar: 'تفاصيل المصروف', en: 'Expense details'),
  branch(ar: 'الفرع', en: 'Branch'),
  account(ar: 'الحساب المالي', en: 'Financial account'),
  fixedAccount(ar: 'الحساب النقدي · {account}', en: 'Cash account · {account}'),
  category(ar: 'الفئة', en: 'Category'),
  payee(ar: 'المستفيد (اختياري)', en: 'Payee (optional)'),
  addOptionalPayee(ar: 'إضافة مستفيد (اختياري)', en: 'Add payee (optional)'),
  reference(ar: 'رقم المستند الخارجي', en: 'External document number'),
  referenceHelp(
    ar: 'رقم الوصل أو الشيك أو الحوالة، اختياري',
    en: 'Receipt, cheque, or transfer number, optional',
  ),
  searchDocuments(ar: 'رقم المستند أو الملاحظة', en: 'Document number or note'),
  amountByCurrency(ar: 'المبلغ ضمن العملة', en: 'Amount within currency'),
  amount(ar: 'المبلغ', en: 'Amount'),
  currency(ar: 'العملة', en: 'Currency'),
  rate(ar: 'سعر الصرف الدفتري', en: 'Book FX rate'),
  date(ar: 'التاريخ', en: 'Date'),
  notes(ar: 'الملاحظات', en: 'Notes'),
  receipt(ar: 'الإيصال', en: 'Receipt'),
  upload(ar: 'اختيار إيصال', en: 'Choose receipt'),
  replace(ar: 'استبدال الإيصال', en: 'Replace receipt'),
  remove(ar: 'إزالة الاختيار', en: 'Remove selection'),
  status(ar: 'الحالة', en: 'Status'),
  draft(ar: 'مسودة', en: 'Draft'),
  posted(ar: 'مرحّل', en: 'Posted'),
  reversed(ar: 'معكوس', en: 'Reversed'),
  empty(ar: 'لا توجد مصروفات', en: 'No expenses'),
  emptyDescription(
    ar: 'سجّل مصروفاً جديداً للفرع الحالي.',
    en: 'Record an expense for this branch.',
  ),
  noResults(ar: 'لا توجد نتائج', en: 'No matching expenses'),
  clearFilters(
    ar: 'غيّر الفلاتر لعرض المصروفات.',
    en: 'Change the filters to see expenses.',
  ),
  saveDraft(ar: 'حفظ مسودة', en: 'Save draft'),
  post(ar: 'ترحيل', en: 'Post'),
  reverse(ar: 'عكس المصروف', en: 'Reverse expense'),
  reverseReason(ar: 'سبب العكس', en: 'Reversal reason'),
  confirmReverse(
    ar: 'سيُنشأ مستند معاكس ويُعاد المبلغ إلى الحساب المالي.',
    en: 'A reversing document will restore the amount to the financial account.',
  ),
  confirmPost(
    ar: 'سيُخصم المبلغ من الحساب المالي عند الترحيل.',
    en: 'Posting will deduct the amount from the financial account.',
  ),
  required(ar: 'هذا الحقل مطلوب', en: 'Required field'),
  invalidAmount(
    ar: 'أدخل مبلغاً موجباً صالحاً',
    en: 'Enter a valid positive amount',
  ),
  tooLong(
    ar: 'النص أطول من الحد المسموح',
    en: 'Text exceeds the allowed length',
  ),
  readOnly(
    ar: 'لا تملك صلاحية التشغيل على هذا الفرع.',
    en: 'You cannot operate this branch.',
  ),
  noBranch(ar: 'اختر فرعاً أولاً.', en: 'Select a branch first.'),
  noAccounts(
    ar: 'لا يوجد حساب مالي فعّال في هذا الفرع.',
    en: 'No active financial account in this branch.',
  ),
  noCategories(
    ar: 'لا توجد فئة مصروف فعالة.',
    en: 'No active expense category.',
  ),
  rateUnavailable(
    ar: 'تعذّر الحصول على سعر صرف دفتري معتمد.',
    en: 'Approved book FX rate unavailable.',
  ),
  draftRetained(
    ar: 'حُفظت المسودة. أعد محاولة الترحيل دون إنشاء مصروف آخر.',
    en: 'Draft saved. Retry posting without creating another expense.',
  ),
  attachAfterPost(
    ar: 'لا يمكن إرفاق الإيصال إلا بعد الترحيل. أزل اختيار الإيصال لحفظ المسودة.',
    en: 'Receipts can only be attached after posting. Remove the receipt selection to save a draft.',
  ),
  postedAttachFailed(
    ar: 'تم الترحيل، لكن تعذّر إرفاق الإيصال. أعد محاولة الإرفاق.',
    en: 'Posted, but attaching the receipt failed. Retry attachment.',
  ),
  attach(ar: 'إرفاق الإيصال', en: 'Attach receipt'),
  receiptPresent(ar: 'إيصال مرفق', en: 'Receipt attached'),
  receiptAbsent(ar: 'لا إيصال', en: 'No receipt');

  const ExpenseKeys({required this.ar, required this.en});
  @override
  final String ar, en;
  @override
  String get key => 'expenses.$name';

  static ExpenseKeys statusKey(String status) => switch (status) {
    'DRAFT' => draft,
    'POSTED' => posted,
    'REVERSED' => reversed,
    _ => ExpenseKeys.status,
  };
}
