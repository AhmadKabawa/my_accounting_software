import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ReturnKeys implements AppKey {
  title('مرتجعات المشتريات', 'Purchase returns'),
  description(
    'مراجعة وإرجاع بنود فواتير الشراء',
    'Review and return purchase invoice items',
  ),
  add('مرتجع جديد', 'New return'),
  invoiceAction('مرتجع', 'Return'),
  invoice('الفاتورة الأصلية', 'Original invoice'),
  pickInvoice('اختر فاتورة شراء مرحّلة', 'Select a posted purchase invoice'),
  invoiceDenied(
    'لا تتوفر فاتورة مرحّلة في نطاق التشغيل المحدد',
    'No posted invoice in the selected operating scope',
  ),
  branchDenied(
    'يلزم تشغيل على فرع ومستودع الفاتورة',
    'Operating access to the invoice branch and warehouse is required',
  ),
  number('رقم المرتجع', 'Return number'),
  supplier('المورد', 'Supplier'),
  branch('الفرع', 'Branch'),
  warehouse('المستودع', 'Warehouse'),
  date('تاريخ المرتجع', 'Return date'),
  invoiceDate('تاريخ الفاتورة', 'Invoice date'),
  currency('العملة', 'Currency'),
  settlement('طريقة التسوية', 'Settlement method'),
  status('الحالة', 'Status'),
  total('الإجمالي', 'Total'),
  value('القيمة', 'Value'),
  tax('الضريبة', 'Tax'),
  discount('الخصم', 'Discount'),
  all('الكل', 'All'),
  draft('مسودة', 'Draft'),
  posted('مرحّل', 'Posted'),
  cancelled('ملغى', 'Cancelled'),
  empty('لا توجد مرتجعات مشتريات', 'No purchase returns'),
  noResults('لا توجد مرتجعات مطابقة', 'No matching returns'),
  search('ابحث برقم المرتجع', 'Search by return number'),
  credit('رصيد دائن لدى المورد', 'Supplier credit'),
  creditImpact(
    'يخفض مديونية المورد بقيمة المرتجع.',
    'Reduces the supplier balance by the return amount.',
  ),
  refund('استرداد نقدي', 'Cash refund'),
  refundImpact(
    'يُرحَّل سند الاسترداد قبل ترحيل المرتجع.',
    'The refund voucher posts before the purchase return.',
  ),
  reason('سبب الإرجاع', 'Return reason'),
  notes('ملاحظات', 'Notes'),
  quantity('كمية الإرجاع', 'Return quantity'),
  purchased('المشترى', 'Purchased'),
  returned('المرتجع المرحّل', 'Posted returns'),
  available('المتاح للإرجاع', 'Returnable'),
  pieces('القطع', 'Pieces'),
  unitCost('تكلفة الوحدة', 'Unit cost'),
  allAvailable('إرجاع كل المتاح', 'Return all available'),
  preview('معاينة غير ملزمة', 'Estimate before posting'),
  draftAmount(
    'تظهر القيمة المعتمدة بعد الترحيل.',
    'The posted total is available after posting.',
  ),
  save('حفظ المسودة', 'Save draft'),
  post('ترحيل المرتجع', 'Post return'),
  retryPost('إعادة محاولة الترحيل', 'Retry posting'),
  openRefund('فتح سند الاسترداد', 'Open refund voucher'),
  resumeRefund('متابعة سند الاسترداد', 'Resume refund voucher'),
  checkRefund('إعادة فحص سند الاسترداد', 'Check refund voucher again'),
  refunded(
    'رُحّل سند الاسترداد وأصبحت البنود مقفلة.',
    'The refund voucher is posted and return items are locked.',
  ),
  refundDraft(
    'يوجد سند استرداد لهذه المسودة. تابع السند نفسه.',
    'A refund voucher exists for this draft. Resume that voucher.',
  ),
  refundConflict(
    'تعذّر التحقق من سند استرداد وحيد. راجع التخصيصات مع المالية.',
    'A single refund voucher could not be verified. Review its allocations with Finance.',
  ),
  refundPermission(
    'يتطلب الاسترداد صلاحية سندات الدفع على الفرع.',
    'A refund requires payment voucher access for the branch.',
  ),
  discountBlocked(
    'تحتوي الفاتورة على خصم لا تحتسبه خدمة الترحيل. ترحيل المرتجع معطّل.',
    'The invoice has a discount that the posting service omits. Posting is disabled.',
  ),
  invalidDraft(
    'اختر المستودع، وأدخل السبب والكميات ضمن المتاح.',
    'Choose a warehouse and enter a reason and returnable quantities.',
  ),
  itemsLocked(
    'بنود المرتجع مقفلة. أعد فتح المستند للتحقق من حالته.',
    'Return items are locked. Reopen the document to check its status.',
  ),
  linkMismatch(
    'رابط الفاتورة أو سند الاسترداد غير مطابق. راجع المستند الأصلي.',
    'The invoice or refund link does not match. Review the original document.',
  ),
  missingRpc(
    'خدمة حفظ مسودة المرتجع غير متاحة في البيئة الحالية.',
    'The return draft service is unavailable in this environment.',
  ),
  stockPermission(
    'تتطلب مراجعة الرصيد قراءة مخزون المستودع.',
    'Stock verification requires warehouse stock read access.',
  ),
  stockChanged(
    'تغيّر المخزون أو الكمية المتاحة للإرجاع. راجع الكميات.',
    'Stock or returnable quantities changed. Review the quantities.',
  ),
  changedElsewhere(
    'تغيّرت المسودة في جلسة أخرى. أعد فتحها قبل المتابعة.',
    'The draft changed in another session. Reopen it to continue.',
  ),
  confirmation(
    'سيخرج {pieces} قطعة من المخزون، ويُخفّض دين المورد بـ {total}. لا يمكن العكس.',
    '{pieces} pieces will leave stock and the supplier balance will decrease by {total}. This cannot be reversed.',
  ),
  cashConfirmation(
    'سيخرج {pieces} قطعة من المخزون بعد اعتماد استرداد {total}. لا يمكن عكس المرتجع.',
    '{pieces} pieces will leave stock after the {total} refund. The return cannot be reversed.',
  ),
  invoiceLines('بنود الفاتورة', 'Invoice items'),
  lines('بنود المرتجع', 'Return items'),
  noLines(
    'لا توجد بنود متاحة في الفاتورة.',
    'There are no available invoice items.',
  ),
  details('تفاصيل المرتجع', 'Return details'),
  voucher('سند الاسترداد', 'Refund voucher'),
  movement('حركة الصنف', 'Variant movement history');

  const ReturnKeys(this.ar, this.en);
  @override
  final String ar, en;
  @override
  String get key => 'purchaseReturn.$name';
}

ReturnKeys returnStatusKey(String code) => switch (code) {
  'DRAFT' => ReturnKeys.draft,
  'POSTED' => ReturnKeys.posted,
  _ => ReturnKeys.cancelled,
};
