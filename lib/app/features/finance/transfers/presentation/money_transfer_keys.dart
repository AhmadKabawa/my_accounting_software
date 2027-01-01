import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum MoneyTransferKeys implements AppKey {
  recover(ar: 'هذه عملية لم يكتمل تأكيدها. احفظ للتحقق من المسودة دون ترحيل.', en: 'Unconfirmed transfer. Save to reconcile the draft without posting.'),
  cancelDraft(ar: 'إلغاء مسودة التحويل', en: 'Cancel transfer draft'),
  confirmCancel(ar: 'هل تريد إلغاء هذه المسودة دون ترحيل أي مبلغ؟', en: 'Cancel this draft without posting any funds?'),
  cancelledDraft(ar: 'أُلغيت مسودة التحويل', en: 'Transfer draft cancelled'),
  title(ar: 'التحويلات المالية', en: 'Money transfers'),
  description(ar: 'تحويل الأموال بين الحسابات المالية.', en: 'Transfer funds between financial accounts.'),
  create(ar: 'تحويل جديد', en: 'New transfer'),
  edit(ar: 'تعديل المسودة', en: 'Edit draft'),
  detail(ar: 'تفاصيل التحويل', en: 'Transfer details'),
  search(ar: 'بحث بالرقم أو الملاحظات', en: 'Search ID or notes'),
  from(ar: 'حساب المصدر', en: 'Source account'),
  to(ar: 'حساب الوجهة', en: 'Destination account'),
  date(ar: 'تاريخ التحويل', en: 'Transfer date'),
  sent(ar: 'المبلغ المرسل', en: 'Sent amount'),
  received(ar: 'المبلغ المستلم', en: 'Received amount'),
  rate(ar: 'سعر التحويل (المستلم ÷ المرسل)', en: 'Exchange rate (received ÷ sent)'),
  balance(ar: 'الرصيد المتاح للقراءة', en: 'Readable balance'),
  ratePreview(ar: 'معاينة السعر؛ يحسب الخادم السعر النهائي.', en: 'Rate preview; the server calculates the final rate.'),
  sourceHelp(ar: 'المبلغ الذي يخرج من حساب المصدر بعملته.', en: 'Amount leaving the source account in its currency.'),
  destinationHelp(ar: 'المبلغ الذي يدخل حساب الوجهة بعملته.', en: 'Amount entering the destination account in its currency.'),
  notes(ar: 'ملاحظات', en: 'Notes'),
  party(ar: 'الطرف المرتبط (اختياري)', en: 'Related party (optional)'),
  number(ar: 'رقم السجل', en: 'Record ID'),
  original(ar: 'التحويل الأصلي', en: 'Original transfer'),
  reversal(ar: 'التحويل العاكس', en: 'Reversal transfer'),
  empty(ar: 'لا توجد تحويلات', en: 'No transfers'),
  noResults(ar: 'لا توجد تحويلات مطابقة', en: 'No matching transfers'),
  noResultsDescription(ar: 'غيّر البحث أو الفلاتر.', en: 'Change the search or filters.'),
  readOnly(ar: 'قراءة فقط', en: 'Read only'),
  unavailable(ar: 'غير متاح', en: 'Unavailable'),
  all(ar: 'الكل', en: 'All'),
  status(ar: 'الحالة', en: 'Status'),
  draft(ar: 'مسودة', en: 'Draft'),
  posted(ar: 'مرحّل', en: 'Posted'),
  reversed(ar: 'معكوس', en: 'Reversed'),
  cancelled(ar: 'ملغى', en: 'Cancelled'),
  post(ar: 'ترحيل التحويل', en: 'Post transfer'),
  reverse(ar: 'عكس', en: 'Reverse'),
  reverseTitle(ar: 'عكس التحويل', en: 'Reverse transfer'),
  reason(ar: 'سبب العكس', en: 'Reason for reversal'),
  requiredReason(ar: 'أدخل سبب العكس.', en: 'Enter a reason for reversal.'),
  reverseWarning(
    ar: 'سيُسجّل التحويل العكسي والقيد العكسي بتاريخ اليوم. لا يمكن التراجع عن هذه العملية.',
    en: 'The reversal transfer and journal entry will be dated today. This cannot be undone.',
  ),
  missingJournal(
    ar: 'لا يوجد قيد مرحّل لهذا التحويل يمكن عكسه.',
    en: 'There is no posted journal entry to reverse for this transfer.',
  ),
  saveDraft(ar: 'حفظ مسودة', en: 'Save draft'),
  confirmPost(ar: 'ترحيل {sent} من {from} إلى {to} بمبلغ مستلم {received}؟', en: 'Post {sent} from {from} to {to}, receiving {received}?'),
  invalid(ar: 'تحقق من الحسابين والمبالغ والتاريخ والعملات.', en: 'Check the accounts, amounts, date and currencies.'),
  pending(ar: 'تعذّر تأكيد العملية. أعد قراءة السجل قبل إعادة المحاولة.', en: 'Operation could not be verified. Reload the record before retrying.'),
  fxResult(ar: 'تم الترحيل. فرق العملة بعملة الأساس: {amount}', en: 'Posted. FX difference in base currency: {amount}'),
  fxUnavailable(ar: 'تم الترحيل، لكن فرق العملة غير متاح في الرد.', en: 'Posted, but the FX difference is unavailable in the response.');
  const MoneyTransferKeys({required this.ar, required this.en});
  @override
  final String ar, en;
  @override
  String get key => 'moneyTransfers.$name';
}
