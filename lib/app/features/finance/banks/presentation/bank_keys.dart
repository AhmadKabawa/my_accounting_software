import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum BankKeys implements AppKey {
  banks(ar: 'البنوك', en: 'Banks'),
  accounts(ar: 'الحسابات البنكية', en: 'Bank accounts'),
  name(ar: 'الاسم', en: 'Name'),
  code(ar: 'الرمز', en: 'Code'),
  accountName(ar: 'اسم الحساب', en: 'Account name'),
  number(ar: 'رقم الحساب', en: 'Account number'),
  branch(ar: 'الفرع', en: 'Branch'),
  currency(ar: 'العملة', en: 'Currency'),
  global(ar: 'بلا فرع', en: 'No branch'),
  newBank(ar: 'إضافة بنك', en: 'Add bank'),
  newAccount(ar: 'حساب بنكي جديد', en: 'New bank account'),
  edit(ar: 'تعديل', en: 'Edit'),
  active(ar: 'فعّال', en: 'Active'),
  inactive(ar: 'معطّل', en: 'Inactive'),
  status(ar: 'الحالة', en: 'Status'),
  all(ar: 'الكل', en: 'All'),
  total(ar: 'الإجمالي', en: 'Total'),
  delete(ar: 'حذف', en: 'Delete'),
  deleteUnavailable(
    ar: 'لا تتوفر آلية حذف آمنة لهذا البنك.',
    en: 'No safe delete operation is available for this bank.',
  ),
  readOnly(ar: 'قراءة فقط', en: 'Read only'),
  permissionRequired(
    ar: 'لا تملك صلاحية هذا الإجراء.',
    en: 'You do not have permission for this action.',
  ),
  bankCodeHint(
    ar: 'استخدم رمزاً ثابتاً وفريداً للبنك.',
    en: 'Use a stable, unique code for this bank.',
  ),
  accountReferenceHint(
    ar: 'يُحدد الفرع والعملة وفق نطاق صلاحياتك.',
    en: 'Branch and currency choices follow your access scope.',
  ),
  searchBanks(ar: 'بحث بالاسم أو الرمز', en: 'Search by name or code'),
  searchAccounts(ar: 'بحث بالاسم أو رقم الحساب',
    en: 'Search by name or account number'),
  noBanks(ar: 'لا بنوك', en: 'No banks'),
  noAccounts(ar: 'لا حسابات بنكية', en: 'No bank accounts'),
  noResults(ar: 'لا نتائج مطابقة', en: 'No matching results'),
  emptyDescription(ar: 'غيّر البحث أو أضف سجلاً عند توفر الصلاحية.',
    en: 'Change the search or add a record if permitted.'),
  activate(ar: 'تفعيل', en: 'Activate'),
  deactivate(ar: 'تعطيل', en: 'Deactivate'),
  confirmStatus(ar: 'سيتم تغيير حالة هذا السجل دون حذف أو تعديل الرصيد.',
    en: 'Only this record status will change; balances will not be edited.'),
  bankInactive(ar: 'فعّل البنك قبل إنشاء حسابات جديدة.',
    en: 'Activate this bank before creating new accounts.'),
  sourceFixed(ar: 'الفرع والعملة ثابتان بعد إنشاء الحساب.',
    en: 'The branch and currency are fixed after creation.'),
  saved(ar: 'تم الحفظ', en: 'Saved'),
  statusSaved(ar: 'تم تغيير الحالة', en: 'Status updated'),
  invalid(ar: 'تحقق من الحقول المطلوبة.', en: 'Check required fields.'),
  unknown(ar: 'مرجع غير متاح', en: 'Reference unavailable');

  const BankKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'banks.${toString().split('.').last}';
}

