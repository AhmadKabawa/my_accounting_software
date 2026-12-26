import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum PaymentVoucherKeys implements AppKey {
  supplierPaymentDescription(
    ar: 'سداد مستحقات المورد أو تسجيل دفعة مقدمة',
    en: 'Settle a supplier balance or record an advance',
  ),
  customerReceiptDescription(
    ar: 'قبض مبلغ من الزبون',
    en: 'Receive a customer payment',
  ),
  refundDescription(
    ar: 'تسجيل استرداد مرتبط بالطرف',
    en: 'Record a refund for the party',
  ),
  unavailable(ar: 'غير متاح', en: 'Unavailable'),
  noMatch(ar: 'لا توجد سندات مطابقة', en: 'No matching vouchers'),
  fullyAllocate(
    ar: 'وزّع كامل الاسترداد على المرتجعات',
    en: 'Allocate the entire refund to returns',
  ),
  type(ar: 'النوع', en: 'Type'),
  reason(ar: 'السبب', en: 'Reason'),
  pick(
    ar: 'اختر الطرف لعرض الحسابات والمستندات',
    en: 'Choose a party to see accounts and documents',
  ),
  partial(
    ar: 'حُفظ جزئياً، راجع المسودة',
    en: 'Partially saved. Review the draft',
  ),
  auto(ar: 'توزيع تلقائي', en: 'Auto allocate'),
  clear(ar: 'مسح', en: 'Clear'),
  addLine(ar: 'إضافة سطر', en: 'Add line'),
  remove(ar: 'إزالة السطر', en: 'Remove line'),
  due(ar: 'الاستحقاق', en: 'Due'),
  before(ar: 'الرصيد قبل', en: 'Balance before'),
  after(ar: 'الرصيد بعد', en: 'Balance after'),
  discard(ar: 'تجاهل التغييرات غير المحفوظة؟', en: 'Discard unsaved changes?'),
  apply(ar: 'تطبيق سلفة', en: 'Apply advance'),
  cash(ar: 'نقداً', en: 'Cash'),
  card(ar: 'بطاقة', en: 'Card'),
  bankTransfer(ar: 'حوالة مصرفية', en: 'Bank transfer'),
  cheque(ar: 'شيك', en: 'Cheque'),
  eWallet(ar: 'محفظة إلكترونية', en: 'E-wallet'),
  credit(ar: 'آجل', en: 'On credit'),
  now(ar: 'دفع الآن', en: 'Pay now'),
  retryPayment(ar: 'إعادة محاولة الدفع', en: 'Retry payment'),
  voucher(ar: 'سند دفع', en: 'Payment voucher'),
  empty(ar: 'لا توجد مستندات مفتوحة', en: 'No open documents'),
  supplierRefund(ar: 'استرداد من مورد', en: 'Supplier refund'),
  customerRefund(ar: 'رد إلى زبون', en: 'Customer refund'),
  from(ar: 'من تاريخ', en: 'From'),
  to(ar: 'إلى تاريخ', en: 'To'),
  description(
    ar: 'تسجيل المدفوعات والمقبوضات والاستردادات',
    en: 'Record payments, receipts and refunds',
  ),
  title(ar: 'سندات الدفع والقبض', en: 'Payment and receipt vouchers'),
  search(
    ar: 'ابحث برقم السند أو المرجع أو الطرف',
    en: 'Search by voucher, reference or party',
  ),
  add(ar: 'سند جديد', en: 'New voucher'),
  supplierPayment(ar: 'دفع لمورد', en: 'Supplier payment'),
  customerReceipt(ar: 'قبض من عميل', en: 'Customer receipt'),
  advance(ar: 'سلفة', en: 'Advance'),
  refund(ar: 'استرداد', en: 'Refund'),
  party(ar: 'الطرف', en: 'Party'),
  paymentDate(ar: 'تاريخ السند', en: 'Payment date'),
  branch(ar: 'الفرع', en: 'Branch'),
  account(ar: 'الحساب المالي', en: 'Financial account'),
  currency(ar: 'العملة', en: 'Currency'),
  amount(ar: 'المبلغ', en: 'Amount'),
  method(ar: 'وسيلة الدفع', en: 'Payment method'),
  direction(ar: 'الاتجاه', en: 'Direction'),
  incoming(ar: 'وارد', en: 'Incoming'),
  outgoing(ar: 'صادر', en: 'Outgoing'),
  rateSide(ar: 'جانب سعر الصرف', en: 'Rate side'),
  allocations(ar: 'تخصيص المبلغ', en: 'Allocations'),
  openDocuments(ar: 'المستندات المفتوحة', en: 'Open documents'),
  remaining(ar: 'المتبقي', en: 'Remaining'),
  settled(ar: 'المسدد', en: 'Settled'),
  sourceAmount(ar: 'المبلغ من الحساب', en: 'Source amount'),
  exchangeRate(ar: 'سعر الصرف', en: 'Exchange rate'),
  reference(ar: 'المرجع', en: 'Reference'),
  notes(ar: 'ملاحظات', en: 'Notes'),
  status(ar: 'الحالة', en: 'Status'),
  draft(ar: 'مسودة', en: 'Draft'),
  posted(ar: 'مرحّل', en: 'Posted'),
  reversed(ar: 'معكوس', en: 'Reversed'),
  cancelled(ar: 'ملغي', en: 'Cancelled'),
  saveDraft(ar: 'حفظ المسودة', en: 'Save draft'),
  post(ar: 'ترحيل السند', en: 'Post voucher'),
  reverse(ar: 'عكس السند', en: 'Reverse voucher'),
  reverseReason(ar: 'سبب العكس', en: 'Reversal reason'),
  postConfirm(
    ar: 'سيتم تحديث الحساب المالي ورصيد الطرف. لا يمكن تعديل السند بعد الترحيل.',
    en: 'Posting updates the financial account and party balance. The voucher cannot be edited afterwards.',
  ),
  noResults(ar: 'لا توجد سندات', en: 'No vouchers found'),
  saved(ar: 'تم حفظ المسودة', en: 'Draft saved'),
  deleted(ar: 'تم حذف المسودة', en: 'Draft deleted'),
  postedMessage(ar: 'تم ترحيل السند', en: 'Voucher posted'),
  reversedMessage(ar: 'تم عكس السند', en: 'Voucher reversed'),
  required(ar: 'هذا الحقل مطلوب', en: 'This field is required'),
  positiveAmount(
    ar: 'يجب أن يكون المبلغ أكبر من صفر',
    en: 'Amount must be greater than zero',
  ),
  fxRequired(
    ar: 'أدخل المبلغين وسعر الصرف للتخصيص بين عملتين',
    en: 'Enter both amounts and the exchange rate for cross-currency allocation',
  ),
  overAllocated(
    ar: 'مجموع التخصيص يتجاوز مبلغ السطر',
    en: 'Allocations exceed the payment line amount',
  );

  const PaymentVoucherKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'finance.payments.${toString().split('.').last}';
}
