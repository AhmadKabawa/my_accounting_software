import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ExchangeRatesKeys implements AppKey {
  title(ar: 'أسعار الصرف', en: 'Exchange rates'),
  add(ar: 'سعر صرف جديد', en: 'New exchange rate'),
  addTitle(ar: 'إضافة سعر صرف', en: 'Add exchange rate'),
  similarTitle(ar: 'إدخال سعر مشابه', en: 'Add similar rate'),
  similar(ar: 'سعر جديد مشابه', en: 'New similar rate'),
  from(ar: 'من عملة', en: 'From currency'),
  to(ar: 'إلى عملة', en: 'To currency'),
  currencyRequired(ar: 'اختر العملة', en: 'Choose a currency'),
  currency(ar: 'العملة', en: 'Currency'),
  baseEquation(ar: '1 USD =', en: '1 USD ='),
  rate(ar: 'السعر الدفتري', en: 'Book quote'),
  buyQuote(ar: 'شراء الدولار', en: 'USD buy quote'),
  sellQuote(ar: 'بيع الدولار', en: 'USD sell quote'),
  bookQuote(ar: 'السعر الدفتري', en: 'Book quote'),
  buyQuoteHint(
    ar: 'الصراف يشتري منك الدولار بهذا السعر (الأقل).',
    en: 'The exchanger buys dollars from you at this rate (the lower one).',
  ),
  sellQuoteHint(
    ar: 'الصراف يبيعك الدولار بهذا السعر (الأعلى).',
    en: 'The exchanger sells you dollars at this rate (the higher one).',
  ),
  defaultNote(ar: 'السعر من الصراف', en: 'Rate from the money exchanger'),
  bookMidpointHint(
    ar: 'يُحسب تلقائيًا من سعرَي الشراء والبيع، ويمكن تعديله.',
    en: 'Calculated from the buy and sell rates. You can edit it.',
  ),
  resetBookMidpoint(ar: 'استخدام السعر الوسطي', en: 'Use midpoint'),
  equation(
    ar: '\u20681 USD =\u2069 {rate} {to}',
    en: '\u20681 USD =\u2069 {rate} {to}',
  ),
  date(ar: 'التاريخ', en: 'Date'),
  time(ar: 'الساعة', en: 'Time'),
  source(ar: 'المصدر', en: 'Source'),
  note(ar: 'ملاحظة / سبب', en: 'Note / reason'),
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
  latest(ar: 'آخر أسعار USD المعتمدة', en: 'Latest approved USD quotes'),
  crossRates(
    ar: 'أسعار متقاطعة محسوبة (للقراءة فقط)',
    en: 'Calculated cross rates (read-only)',
  ),
  crossBuy(ar: 'شراء', en: 'Buy'),
  crossSell(ar: 'بيع', en: 'Sell'),
  crossBook(ar: 'دفتر', en: 'Book'),
  noLatest(
    ar: 'لا توجد أسعار معتمدة بعد',
    en: 'No approved exchange rates yet',
  ),
  empty(ar: 'لا توجد أسعار صرف', en: 'No exchange rates'),
  emptyDescription(
    ar: 'أضف أول سعر صرف مقابل الدولار.',
    en: 'Add the first exchange rate against USD.',
  ),
  noResults(ar: 'لا توجد نتائج', en: 'No results'),
  noResultsDescription(
    ar: 'غيّر الفلاتر أو مدى التاريخ.',
    en: 'Change the filters or date range.',
  ),
  required(ar: 'هذا الحقل مطلوب', en: 'This field is required'),
  differentCurrencies(
    ar: 'يجب اختيار عملة غير الدولار',
    en: 'Choose a currency other than USD',
  ),
  activeCurrencies(
    ar: 'يجب أن تكون العملة فعّالة',
    en: 'The currency must be active',
  ),
  currenciesLoadError(
    ar: 'تعذر تحميل العملات',
    en: 'Could not load currencies',
  ),
  positiveRate(
    ar: 'يجب أن يكون السعر أكبر من صفر',
    en: 'Quote must be greater than zero',
  ),
  ratePrecision(
    ar: 'السعر يقبل حتى 8 منازل عشرية',
    en: 'Quote supports up to 8 decimal places',
  ),
  rateTooLarge(
    ar: 'السعر يتجاوز الحد المسموح',
    en: 'Quote exceeds the supported range',
  ),
  quoteOrder(
    ar: 'يجب أن يكون شراء الدولار ≤ السعر الدفتري ≤ بيع الدولار',
    en: 'Require buy ≤ book ≤ sell',
  ),
  dateInvalid(ar: 'أدخل تاريخاً صالحاً', en: 'Enter a valid date'),
  manualNoteRequired(
    ar: 'المصدر اليدوي يتطلب سبباً',
    en: 'Manual source requires a reason',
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
    en: 'A rate already exists for this currency on this timestamp',
  ),
  invalidCurrency(
    ar: 'العملة غير صالحة',
    en: 'The selected currency is invalid',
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
