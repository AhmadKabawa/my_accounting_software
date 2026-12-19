import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ExchangeRatesKeys implements AppKey {
  title(ar: 'أسعار الصرف', en: 'Exchange rates'),
  add(ar: 'سعر صرف جديد', en: 'New exchange rate'),
  addTitle(ar: 'إضافة سعر صرف', en: 'Add exchange rate'),
  similarTitle(ar: 'إدخال سعر مشابه', en: 'Add similar rate'),
  similar(ar: 'سعر جديد مشابه', en: 'New similar rate'),
  from(ar: 'من عملة', en: 'From currency'),
  to(ar: 'إلى عملة', en: 'To currency'),
  rate(ar: 'السعر', en: 'Rate'),
  equation(
    ar: '\u20681\u2069 {from} = {rate} {to}',
    en: '\u20681\u2069 {from} = {rate} {to}',
  ),
  date(ar: 'التاريخ', en: 'Date'),
  source(ar: 'المصدر', en: 'Source'),
  note(ar: 'ملاحظة', en: 'Note'),
  approved(ar: 'معتمد', en: 'Approved'),
  pending(ar: 'غير معتمد', en: 'Pending'),
  createdBy(ar: 'أنشأه', en: 'Created by'),
  manual(ar: 'يدوي', en: 'Manual'),
  system(ar: 'النظام', en: 'System'),
  bank(ar: 'مصرف', en: 'Bank'),
  market(ar: 'السوق', en: 'Market'),
  approve(ar: 'اعتماد', en: 'Approve'),
  stop(ar: 'إيقاف الاعتماد', en: 'Stop approval'),
  approveTitle(ar: 'اعتماد سعر الصرف', en: 'Approve exchange rate'),
  approveMessage(
    ar: 'هل تريد اعتماد هذا السعر؟',
    en: 'Approve this exchange rate?',
  ),
  stopTitle(ar: 'إيقاف اعتماد السعر', en: 'Stop rate approval'),
  stopMessage(
    ar: 'هل تريد إيقاف اعتماد هذا السعر؟',
    en: 'Stop approval for this rate?',
  ),
  dateFrom(ar: 'من تاريخ', en: 'From date'),
  dateTo(ar: 'إلى تاريخ', en: 'To date'),
  allSources(ar: 'كل المصادر', en: 'All sources'),
  allApproval(ar: 'كل الحالات', en: 'All approval states'),
  allCurrencies(ar: 'كل العملات', en: 'All currencies'),
  search(ar: 'ابحث بالملاحظة أو المصدر', en: 'Search note or source'),
  latest(ar: 'آخر سعر معتمد لكل زوج', en: 'Latest approved rate per pair'),
  noLatest(
    ar: 'لا توجد أسعار معتمدة بعد',
    en: 'No approved exchange rates yet',
  ),
  empty(ar: 'لا توجد أسعار صرف', en: 'No exchange rates'),
  emptyDescription(
    ar: 'أضف أول سعر صرف بين عملتين.',
    en: 'Add the first rate between two currencies.',
  ),
  noResults(ar: 'لا توجد نتائج', en: 'No results'),
  noResultsDescription(
    ar: 'غيّر الفلاتر أو مدى التاريخ.',
    en: 'Change the filters or date range.',
  ),
  required(ar: 'هذا الحقل مطلوب', en: 'This field is required'),
  differentCurrencies(
    ar: 'يجب اختيار عملتين مختلفتين',
    en: 'Choose two different currencies',
  ),
  activeCurrencies(
    ar: 'يجب أن تكون العملتان فعّالتين',
    en: 'Both currencies must be active',
  ),
  currenciesLoadError(
    ar: 'تعذر تحميل العملات',
    en: 'Could not load currencies',
  ),
  positiveRate(
    ar: 'يجب أن يكون السعر أكبر من صفر',
    en: 'Rate must be greater than zero',
  ),
  ratePrecision(
    ar: 'السعر يقبل حتى 8 منازل عشرية',
    en: 'Rate supports up to 8 decimal places',
  ),
  rateTooLarge(
    ar: 'السعر يتجاوز الحد المسموح',
    en: 'Rate exceeds the supported range',
  ),
  dateInvalid(ar: 'أدخل تاريخاً صالحاً', en: 'Enter a valid date'),
  manualNoteRequired(
    ar: 'المصدر اليدوي يتطلب ملاحظة',
    en: 'Manual source requires a note',
  ),
  manualPermission(
    ar: 'تحتاج إلى صلاحية fx.rate.manual لإضافة سعر يدوي',
    en: 'fx.rate.manual permission is required for manual rates',
  ),
  managePermission(
    ar: 'تحتاج إلى صلاحية fx.rate.manage لهذا المصدر أو الإجراء',
    en: 'fx.rate.manage permission is required for this source or action',
  ),
  duplicate(
    ar: 'يوجد سعر مسجل لهذا الزوج في التاريخ نفسه',
    en: 'A rate already exists for this currency pair on this date',
  ),
  invalidCurrency(
    ar: 'إحدى العملتين غير صالحة',
    en: 'One of the selected currencies is invalid',
  ),
  immutable(
    ar: 'أسعار الصرف سجلات تاريخية؛ لا يمكن تعديلها أو حذفها',
    en: 'Exchange rates are historical records and cannot be edited or deleted',
  ),
  saved(ar: 'تم تسجيل سعر الصرف', en: 'Exchange rate recorded'),
  statusUpdated(
    ar: 'تم تحديث اعتماد سعر الصرف',
    en: 'Exchange-rate approval updated',
  ),
  createdById(ar: 'معرّف المستخدم', en: 'User ID'),
  fromRequired(ar: 'اختر العملة المصدر', en: 'Choose a source currency'),
  toRequired(ar: 'اختر العملة الهدف', en: 'Choose a target currency');

  const ExchangeRatesKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'finance.exchangeRates.${toString().split('.').last}';
}
