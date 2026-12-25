import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum CashboxKeys implements AppKey {
  cashboxes(ar: 'الصناديق', en: 'Cashboxes'),
  currencies(ar: 'عملات الصندوق', en: 'Cashbox currencies'),
  name(ar: 'اسم الصندوق', en: 'Cashbox name'),
  code(ar: 'رمز الصندوق', en: 'Cashbox code'),
  codeHint(
    ar: 'رمز مختصر يساعد على تمييز الصندوق في القوائم.',
    en: 'A short code that helps distinguish this cashbox in lists.',
  ),
  branchHint(
    ar: 'يرتبط الصندوق بفرع واحد، وتُحدد الخيارات وفق صلاحياتك.',
    en: 'A cashbox belongs to one branch; available choices follow your access.',
  ),
  currencyName(ar: 'اسم العملة', en: 'Currency name'),
  currencyCode(ar: 'رمز العملة', en: 'Currency code'),
  branch(ar: 'الفرع', en: 'Branch'),
  currency(ar: 'العملة', en: 'Currency'),
  newCashbox(ar: 'صندوق جديد', en: 'New cashbox'),
  newCurrency(ar: 'إضافة عملة', en: 'Add currency'),
  edit(ar: 'تعديل', en: 'Edit'),
  active(ar: 'فعّال', en: 'Active'),
  inactive(ar: 'معطّل', en: 'Inactive'),
  status(ar: 'الحالة', en: 'Status'),
  all(ar: 'الكل', en: 'All'),
  readOnly(ar: 'قراءة فقط', en: 'Read only'),
  searchCashboxes(ar: 'بحث بالاسم أو الرمز', en: 'Search by name or code'),
  searchCurrencies(ar: 'بحث باسم العملة أو رمزها',
    en: 'Search by currency name or code'),
  noCashboxes(ar: 'لا صناديق', en: 'No cashboxes'),
  noCurrencies(ar: 'لا عملات مضافة', en: 'No currencies added'),
  noResults(ar: 'لا نتائج مطابقة', en: 'No matching results'),
  emptyDescription(ar: 'غيّر البحث أو أضف سجلاً عند توفر الصلاحية.',
    en: 'Change the search or add a record if permitted.'),
  activate(ar: 'تفعيل', en: 'Activate'),
  deactivate(ar: 'تعطيل', en: 'Deactivate'),
  confirmStatus(ar: 'سيُغيّر وضع السجل دون حذف الحركات أو تعديل الرصيد.',
    en: 'Only the record status changes; movements and balances are unchanged.'),
  cashboxInactive(ar: 'فعّل الصندوق قبل إضافة عملة جديدة.',
    en: 'Activate this cashbox before adding a currency.'),
  sourceFixed(ar: 'لا يمكن تغيير فرع صندوق قائم.',
    en: 'An existing cashbox cannot change branch.'),
  statusSaved(ar: 'تم تغيير الحالة', en: 'Status updated'),
  invalid(ar: 'تحقق من الحقول المطلوبة.', en: 'Check required fields.'),
  unknown(ar: 'مرجع غير متاح', en: 'Reference unavailable');

  const CashboxKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cashboxes.${toString().split('.').last}';
}

