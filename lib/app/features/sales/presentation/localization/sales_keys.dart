import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum SalesKeys implements AppKey {
  sales(ar: 'المبيعات', en: 'Sales'),
  shiftSales(ar: 'مبيعات ورديتي', en: 'My shift sales'),
  findInvoiceForReturn(
    ar: 'البحث عن فاتورة للمرتجع',
    en: 'Find invoice for return',
  ),
  backToPos(ar: 'العودة إلى البيع', en: 'Back to checkout'),
  invoices(ar: 'الفواتير', en: 'Invoices'),
  returns(ar: 'المرتجعات', en: 'Returns'),
  invoice(ar: 'فاتورة البيع', en: 'Sales invoice'),
  returnDocument(ar: 'مرتجع مبيعات', en: 'Sales return'),
  searchInvoice(
    ar: 'رقم الفاتورة أو اسم الزبون',
    en: 'Invoice number or customer',
  ),
  scanInvoice(ar: 'مسح باركود الفاتورة', en: 'Scan invoice barcode'),
  scanBranchRequired(
    ar: 'اختر الفرع أولاً لمسح الفاتورة',
    en: 'Select a branch before scanning an invoice',
  ),
  searchReturn(
    ar: 'رقم المرتجع أو الفاتورة أو اسم الزبون',
    en: 'Return number, invoice number or customer',
  ),
  number(ar: 'الرقم', en: 'Number'),
  date(ar: 'التاريخ', en: 'Date'),
  dateFrom(ar: 'من تاريخ', en: 'From date'),
  dateTo(ar: 'إلى تاريخ', en: 'Through date'),
  customer(ar: 'الزبون', en: 'Customer'),
  cashier(ar: 'الكاشير', en: 'Cashier'),
  branch(ar: 'الفرع', en: 'Branch'),
  shift(ar: 'الوردية', en: 'Shift'),
  amount(ar: 'الإجمالي', en: 'Total'),
  paymentStatus(ar: 'حالة السداد', en: 'Payment status'),
  refundMethod(ar: 'طريقة الاسترداد', en: 'Refund method'),
  cash(ar: 'استرداد نقدي', en: 'Cash refund'),
  credit(ar: 'رصيد الزبون', en: 'Customer credit'),
  cashPayment(ar: 'نقداً', en: 'Cash'),
  hasReturn(ar: 'فيها مرتجع', en: 'Has a return'),
  open(ar: 'فتح', en: 'Open'),
  reprint(ar: 'إعادة طباعة', en: 'Reprint'),
  copy(ar: 'نسخة', en: 'Copy'),
  openPdf(ar: 'فتح PDF للطباعة', en: 'Open print PDF'),
  newReturn(ar: 'مرتجع', en: 'Return items'),
  noDocuments(ar: 'لا مستندات في النطاق', en: 'No documents in scope'),
  noMatches(ar: 'لا نتائج مطابقة', en: 'No matching documents'),
  noDocumentsHelp(
    ar: 'غيّر الفترة أو الفلاتر لعرض مستندات أخرى.',
    en: 'Change the dates or filters to see other documents.',
  ),
  items(ar: 'البنود', en: 'Items'),
  payments(ar: 'الدفعات', en: 'Payments'),
  information(ar: 'المعلومات', en: 'Information'),
  quantity(ar: 'الكمية', en: 'Quantity'),
  returned(ar: 'المرتجع سابقاً', en: 'Previously returned'),
  sold(ar: 'المباع', en: 'Sold'),
  remaining(ar: 'المتبقي', en: 'Remaining'),
  unitPrice(ar: 'سعر الوحدة', en: 'Unit price'),
  discount(ar: 'الخصم', en: 'Discount'),
  tax(ar: 'الضريبة', en: 'Tax'),
  rounding(ar: 'فرق التقريب', en: 'Rounding adjustment'),
  remainingBalance(ar: 'المتبقي للسداد', en: 'Balance due'),
  changeGiven(ar: 'الباقي المعاد', en: 'Change given'),
  net(ar: 'الصافي', en: 'Net'),
  method(ar: 'الطريقة', en: 'Method'),
  condition(ar: 'حالة الصنف', en: 'Item condition'),
  reason(ar: 'السبب', en: 'Reason'),
  restock(ar: 'إعادة للمخزون', en: 'Restock'),
  returnedToStock(ar: 'أُعيد للمخزون', en: 'Returned to stock'),
  noStockMovement(ar: 'بلا حركة مخزون', en: 'No stock movement'),
  barcode(ar: 'امسح الباركود', en: 'Scan barcode'),
  barcodeUnavailable(
    ar: 'الباركود لا يطابق بنداً متاحاً للإرجاع.',
    en: 'No returnable item matches this barcode.',
  ),
  returnAll(ar: 'إرجاع الكل', en: 'Return all'),
  selectItem(ar: 'اختيار البند', en: 'Select item'),
  increase(ar: 'زيادة الكمية', en: 'Increase quantity'),
  decrease(ar: 'إنقاص الكمية', en: 'Decrease quantity'),
  sellable(ar: 'قابل للبيع', en: 'Sellable'),
  damaged(ar: 'تالف', en: 'Damaged'),
  defective(ar: 'معيب', en: 'Defective'),
  cashLimit(ar: 'الحد النقدي', en: 'Cash refund limit'),
  paidAmount(ar: 'المبلغ المدفوع', en: 'Amount paid'),
  pieces(ar: 'عدد القطع', en: 'Items selected'),
  estimatedRefund(ar: 'الاسترداد المتوقع', en: 'Estimated refund'),
  postReturn(ar: 'ترحيل المرتجع', en: 'Post return'),
  confirmReturn(
    ar: 'ترحيل {amount} بطريقة {method} نهائي ولا يمكن إلغاؤه.',
    en: 'Post {amount} as {method}. This return cannot be undone.',
  ),
  noRemaining(
    ar: 'لا توجد كمية متبقية للإرجاع.',
    en: 'There are no items left to return.',
  ),
  noCustomer(
    ar: 'رصيد الزبون يتطلب زبوناً محدداً.',
    en: 'Customer credit requires a named customer.',
  ),
  noShift(
    ar: 'افتح وردية في فرع الفاتورة للاسترداد النقدي.',
    en: 'Open a shift at the invoice branch for a cash refund.',
  ),
  noCashAccount(
    ar: 'الصندوق لا يدعم الاسترداد بعملة الفاتورة.',
    en: 'The drawer cannot refund in the invoice currency.',
  ),
  noWarehouse(
    ar: 'لا يوجد مستودع متاح للإرجاع في الفرع.',
    en: 'There is no eligible return warehouse at this branch.',
  ),
  noDamagedWarehouse(
    ar: 'لا يوجد مستودع تالف فعّال في الفرع.',
    en: 'There is no active damaged warehouse at this branch.',
  ),
  overCashLimit(
    ar: 'المبلغ يتجاوز الحد النقدي المتاح.',
    en: 'The amount exceeds the available cash refund limit.',
  ),
  requiredReasons(
    ar: 'أدخل سبباً لكل بند مختار.',
    en: 'Enter a reason for every selected item.',
  ),
  posted(ar: 'تم ترحيل المرتجع', en: 'Return posted'),
  backToInvoice(ar: 'العودة للفاتورة', en: 'Back to invoice'),
  printReceipt(ar: 'طباعة الإيصال', en: 'Print receipt'),
  printError(
    ar: 'تعذّرت طباعة الإيصال.',
    en: 'The receipt could not be printed.',
  ),
  noPayments(ar: 'لا توجد دفعات.', en: 'No payments.'),
  paymentsHidden(
    ar: 'تظهر تفاصيل دفعات الوردية بعد تسجيل الجرد.',
    en: 'Shift payment details are visible after the cash count is recorded.',
  ),
  noReturns(ar: 'لا توجد مرتجعات سابقة.', en: 'No previous returns.'),
  notes(ar: 'الملاحظات', en: 'Notes'),
  dueDate(ar: 'تاريخ الاستحقاق', en: 'Due date'),
  invoiceCode(ar: 'رمز الفاتورة', en: 'Invoice code'),
  subtotal(ar: 'المجموع الفرعي', en: 'Subtotal'),
  digits(ar: 'سعر الصرف', en: 'Exchange rate'),
  pendingRetry(
    ar: 'لم يتأكد الترحيل. أعد إرسال الطلب نفسه للتحقق من النتيجة.',
    en: 'Posting was not confirmed. Retry the same request to check the outcome.',
  ),
  originalInvoice(ar: 'الفاتورة الأصلية', en: 'Original invoice'),
  currencyMismatch(
    ar: 'عملة الاسترداد يجب أن تطابق عملة الفاتورة.',
    en: 'The refund must use the invoice currency.',
  ),
  invalidReturn(
    ar: 'تعذّر ترحيل المرتجع. تحقق من البنود والكمية والوردية.',
    en: 'The return could not be posted. Check items, quantities and shift.',
  ),
  unavailableSale(
    ar: 'الفاتورة أو الدفعة المرتبطة غير صالحة لهذا المرتجع.',
    en: 'The linked invoice or payment is invalid for this return.',
  ),
  alreadyPosted(
    ar: 'تغيّرت حالة المستند. أعد تحميل الفاتورة.',
    en: 'The document status changed. Reload the invoice.',
  ),
  card(ar: 'بطاقة', en: 'Card'),
  bankTransfer(ar: 'حوالة مصرفية', en: 'Bank transfer'),
  cheque(ar: 'شيك', en: 'Cheque'),
  wallet(ar: 'محفظة إلكترونية', en: 'Digital wallet'),
  advance(ar: 'تسديد بسلفة', en: 'Advance application');

  const SalesKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'sales.$name';
}
