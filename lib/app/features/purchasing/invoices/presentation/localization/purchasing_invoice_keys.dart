import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum PurchasingInvoiceKeys implements AppKey {
  paymentVoucher(ar: 'سند دفع', en: 'Payment voucher'),
  retryPayment(ar: 'إعادة محاولة الدفع', en: 'Retry payment'),
  printInvoice(ar: 'طباعة الفاتورة', en: 'Print invoice'),
  printRetry(ar: 'إعادة المحاولة', en: 'Retry'),
  printCurrencyHint(
    ar: 'تغيير العملة لهذه الطباعة فقط؛ تبقى بنود الفاتورة بعملتها الأصلية.',
    en: 'Currency changes apply only to this print; invoice lines retain their original currency.',
  ),
  rateTimeUnknown(
    ar: 'وقت السعر التاريخي غير معروف',
    en: 'Historical rate time unavailable',
  ),
  title(ar: 'فواتير الشراء', en: 'Purchase invoices'),
  overviewGroup(ar: 'إدارة المشتريات', en: 'Purchasing'),
  overviewSubtitle(
    ar: 'الوصول إلى فواتير الشراء ومتابعة دورة المستندات.',
    en: 'Access purchase invoices and follow the document workflow.',
  ),
  overviewSearch(ar: 'بحث في المشتريات', en: 'Search purchasing'),
  overviewSearchHint(ar: 'ابحث عن قسم أو وظيفة', en: 'Search purchasing areas'),
  overviewNoResults(
    ar: 'لا توجد أقسام مطابقة',
    en: 'No matching purchasing areas',
  ),
  invoicesDescription(
    ar: 'إنشاء ومراجعة فواتير الشراء ومتابعة حالاتها.',
    en: 'Create and review purchase invoices and track their status.',
  ),
  search(
    ar: 'ابحث بالمعرّف أو رقم فاتورة المورد',
    en: 'Search ID or supplier invoice number',
  ),
  add(ar: 'فاتورة شراء جديدة', en: 'New purchase invoice'),
  invoiceNumber(ar: 'رقم فاتورة المورد', en: 'Supplier invoice number'),
  supplier(ar: 'المورد', en: 'Supplier'),
  branch(ar: 'الفرع', en: 'Branch'),
  invoiceDate(ar: 'تاريخ الفاتورة', en: 'Invoice date'),
  dueDate(ar: 'تاريخ الاستحقاق', en: 'Due date'),
  currency(ar: 'العملة', en: 'Currency'),
  exchangeRate(ar: 'سعر الصرف', en: 'Exchange rate'),
  warehouse(ar: 'المستودع', en: 'Warehouse'),
  variant(ar: 'المتغير', en: 'Variant'),
  variantSku(ar: 'رمز الصنف', en: 'SKU'),
  quantity(ar: 'الكمية', en: 'Quantity'),
  unitCost(ar: 'تكلفة الوحدة', en: 'Unit cost'),
  discount(ar: 'الخصم', en: 'Discount'),
  tax(ar: 'الضريبة', en: 'Tax'),
  subtotal(ar: 'الإجمالي قبل خصم البنود', en: 'Subtotal before line discounts'),
  subtotalAfterLineDiscounts(
    ar: 'الإجمالي بعد خصم البنود',
    en: 'Subtotal after line discounts',
  ),
  total(ar: 'الإجمالي', en: 'Total'),
  invoiceTotals(ar: 'إجماليات الفاتورة', en: 'Invoice totals'),
  nativeAmountSort(
    ar: 'الإجمالي بعملة الفاتورة',
    en: 'Total in invoice currency',
  ),
  status(ar: 'الحالة', en: 'Status'),
  draft(ar: 'مسودة', en: 'Draft'),
  posted(ar: 'مرحّلة', en: 'Posted'),
  unpaid(ar: 'غير مدفوعة', en: 'Unpaid'),
  partial(ar: 'مدفوعة جزئياً', en: 'Partially paid'),
  paid(ar: 'مدفوعة', en: 'Paid'),
  saveDraft(ar: 'حفظ المسودة', en: 'Save draft'),
  deleteDraft(ar: 'حذف المسودة', en: 'Delete draft'),
  post(ar: 'ترحيل الفاتورة', en: 'Post invoice'),
  postConfirmTitle(ar: 'تأكيد ترحيل الفاتورة', en: 'Confirm invoice posting'),
  postConfirmMessage(
    ar: 'سيُحدّث الترحيل المخزون ورصيد المورد ولا يمكن تعديل الفاتورة بعده.',
    en: 'Posting updates stock and supplier balance; the invoice cannot be edited afterwards.',
  ),
  payNow(ar: 'الدفع عند الاستلام', en: 'Pay on receipt'),
  onCredit(ar: 'على الحساب', en: 'On credit'),
  paymentRetry(
    ar: 'الفاتورة رُحّلت لكن الدفع لم يكتمل. أعد محاولة الدفع فقط.',
    en: 'The invoice posted but payment did not complete. Retry payment only.',
  ),
  noDeletePosted(
    ar: 'لا يمكن حذف فاتورة مرحلة؛ استخدم مرتجع الشراء.',
    en: 'Posted invoices cannot be deleted; use a purchase return.',
  ),
  lineDiscountBlocked(
    ar: 'يُحتسب خصم البند ضمن صافي البنود قبل خصم الفاتورة.',
    en: 'Line discounts are included in the net line subtotal before the invoice-level discount.',
  ),
  noResults(ar: 'لا توجد فواتير', en: 'No invoices found'),
  noMatchingInvoices(
    ar: 'لا توجد فواتير مطابقة',
    en: 'No matching invoices',
  ),
  noInvoicesDescription(
    ar: 'ستظهر فواتير الشراء هنا عند إنشائها.',
    en: 'Purchase invoices appear here once they are created.',
  ),
  listAccessLoadFailed(
    ar: 'تعذّر تحميل نطاق الوصول إلى فواتير الشراء.',
    en: 'Could not load access to purchase invoices.',
  ),
  saved(ar: 'تم حفظ المسودة', en: 'Draft saved'),
  deleted(ar: 'تم حذف المسودة', en: 'Draft deleted'),
  postedMessage(ar: 'تم ترحيل الفاتورة', en: 'Invoice posted'),
  required(ar: 'هذا الحقل مطلوب', en: 'This field is required'),
  invalidQuantity(
    ar: 'يجب أن تكون الكمية أكبر من صفر',
    en: 'Quantity must be greater than zero',
  ),
  invalidCost(
    ar: 'يجب أن تكون التكلفة أكبر من صفر',
    en: 'Cost must be greater than zero',
  ),
  invalidDiscount(
    ar: 'الخصم يتجاوز قيمة البند',
    en: 'Discount exceeds line value',
  ),

  partialSave(
    ar: 'حُفظ جزء من التعديل. راجع المسودة المعاد تحميلها قبل المتابعة.',
    en: 'Part of the edit was saved. Review the reloaded draft before continuing.',
  ),

  saveNeedsReload(
    ar: 'تعذّر التحقق من حالة الحفظ. أعد تحميل المسودة قبل المحاولة مجدداً.',
    en: 'The saved state could not be verified. Reload the draft before retrying.',
  ),

  systemId(ar: 'المعرّف', en: 'ID'),

  paymentState(ar: 'حالة الدفع', en: 'Payment status'),

  documentState(ar: 'حالة المستند', en: 'Document status'),

  readDetails(ar: 'عرض التفاصيل', en: 'View details'),

  cancelled(ar: 'ملغاة', en: 'Cancelled'),

  dateFrom(ar: 'من تاريخ', en: 'From date'),

  dateTo(ar: 'إلى تاريخ', en: 'To date'),

  totalBase(ar: 'الإجمالي بالعملة الأساسية', en: 'Total in base currency'),

  details(ar: 'تفاصيل الفاتورة', en: 'Invoice details'),

  notes(ar: 'ملاحظات', en: 'Notes'),

  readOnly(ar: 'عرض المستند للقراءة فقط', en: 'Read-only document view'),

  invoiceLines(ar: 'بنود الفاتورة', en: 'Invoice items'),
  noLines(ar: 'لا توجد بنود', en: 'No invoice items'),

  emptyDescription(
    ar: 'لم يُعثر على فواتير ضمن الاختيار الحالي.',
    en: 'No invoices match the current selection.',
  ),

  variantId(ar: 'معرّف المتغير', en: 'Variant ID'),
  productCost(ar: 'تكلفة المنتج', en: 'Product cost'),
  productContext(ar: 'سياق المنتج', en: 'Product context'),
  editWarehouseLines(
    ar: 'تعديل بنود {warehouse}',
    en: 'Edit lines for {warehouse}',
  ),
  editDraftLines(ar: 'تعديل بنود المسودة', en: 'Edit draft lines'),
  createFromInvoice(
    ar: 'إنشاء مسودة من هذه الفاتورة',
    en: 'Create draft from this invoice',
  ),
  copyLinesUnavailable(
    ar: 'بعض أصناف الفاتورة غير متاحة في مسودة جديدة',
    en: 'Some variants from this invoice are unavailable for a new draft',
  ),
  scanPending(ar: 'جارٍ التحقق من الباركود', en: 'Checking barcode'),
  scanUnknown(ar: 'الباركود غير معروف', en: 'Barcode not found'),
  scanOutsideMatrix(
    ar: 'الصنف الممسوح خارج مجموعة البنود الحالية',
    en: 'The scanned variant is outside the current line group',
  ),
  matrixUnavailable(
    ar: 'بيانات المتغيرات اللازمة للتعديل غير متاحة.',
    en: 'The variant data required for editing is unavailable.',
  ),
  invalidDraftLines(
    ar: 'راجع الكمية والتكلفة والخصومات واترك بنداً صالحاً واحداً على الأقل.',
    en: 'Check quantities, costs and discounts, and keep at least one valid line.',
  ),
  fillQuantity(ar: 'الكمية لكل متغير', en: 'Quantity per variant'),
  fillCost(ar: 'التكلفة لكل متغير', en: 'Cost per variant'),
  fillCostColor(ar: 'لون تعبئة التكلفة', en: 'Color for cost fill'),
  fillCostEveryColor(
    ar: 'للكل عند عدم اختيار لون',
    en: 'All variants when no color is selected',
  ),
  matrixCostFillEffect(
    ar: 'تعبئة التكلفة تشمل {count} من {total} متغيراً',
    en: 'Cost fill affects {count} of {total} variants',
  ),
  matrixFillEffect(
    ar: 'يشمل التعبئة {count} من {total} متغيراً',
    en: 'Fill applies to {count} of {total} variants',
  ),
  preservedDraftLines(
    ar: 'تُحفظ {count} من البنود الحالية خارج نطاق المصفوفة كما هي.',
    en: '{count} existing lines outside the matrix are preserved.',
  ),

  warehouseId(ar: 'معرّف المستودع', en: 'Warehouse ID'),

  branchId(ar: 'معرّف الفرع', en: 'Branch ID'),

  detailPermissionDenied(
    ar: 'ليس لديك صلاحية لقراءة فواتير الشراء.',
    en: 'You do not have permission to read purchase invoices.',
  ),
  detailBranchDenied(
    ar: 'لا يُسمح لك بعرض فاتورة هذا الفرع.',
    en: 'You cannot view invoices for this branch.',
  ),
  detailNotFound(
    ar: 'الفاتورة غير موجودة أو غير متاحة للعرض.',
    en: 'Invoice not found or unavailable to view.',
  ),
  detailLoadFailed(
    ar: 'تعذّر تحميل تفاصيل الفاتورة. أعد المحاولة.',
    en: 'Could not load invoice details. Please retry.',
  ),
  cleanupFailed(
    ar: 'تعذّر حذف المسودة غير المكتملة. راجعها قبل إنشاء مسودة جديدة.',
    en: 'The incomplete draft could not be deleted. Review it before creating another draft.',
  );

  const PurchasingInvoiceKeys({required this.ar, required this.en});

  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'purchasing.invoices.$name';
}
