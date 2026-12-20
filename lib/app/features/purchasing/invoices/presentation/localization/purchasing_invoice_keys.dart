import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum PurchasingInvoiceKeys implements AppKey {
  title(
    ar: 'فواتير الشراء',
    en: 'Purchase invoices',
  ),
  search(
    ar: 'ابحث بالمعرّف أو رقم فاتورة المورد',
    en: 'Search ID or supplier invoice number',
  ),
  add(
    ar: 'فاتورة شراء جديدة',
    en: 'New purchase invoice',
  ),
  invoiceNumber(
    ar: 'رقم فاتورة المورد',
    en: 'Supplier invoice number',
  ),
  supplier(
    ar: 'المورد',
    en: 'Supplier',
  ),
  branch(
    ar: 'الفرع',
    en: 'Branch',
  ),
  invoiceDate(
    ar: 'تاريخ الفاتورة',
    en: 'Invoice date',
  ),
  dueDate(
    ar: 'تاريخ الاستحقاق',
    en: 'Due date',
  ),
  currency(
    ar: 'العملة',
    en: 'Currency',
  ),
  exchangeRate(
    ar: 'سعر الصرف',
    en: 'Exchange rate',
  ),
  warehouse(
    ar: 'المستودع',
    en: 'Warehouse',
  ),
  variant(
    ar: 'المتغير',
    en: 'Variant',
  ),
  quantity(
    ar: 'الكمية',
    en: 'Quantity',
  ),
  unitCost(
    ar: 'تكلفة الوحدة',
    en: 'Unit cost',
  ),
  discount(
    ar: 'الخصم',
    en: 'Discount',
  ),
  tax(
    ar: 'الضريبة',
    en: 'Tax',
  ),
  subtotal(
    ar: 'الإجمالي بعد خصم البنود',
    en: 'Subtotal after line discounts',
  ),
  total(
    ar: 'الإجمالي',
    en: 'Total',
  ),
  status(
    ar: 'الحالة',
    en: 'Status',
  ),
  draft(
    ar: 'مسودة',
    en: 'Draft',
  ),
  posted(
    ar: 'مرحّلة',
    en: 'Posted',
  ),
  unpaid(
    ar: 'غير مدفوعة',
    en: 'Unpaid',
  ),
  partial(
    ar: 'مدفوعة جزئياً',
    en: 'Partially paid',
  ),
  paid(
    ar: 'مدفوعة',
    en: 'Paid',
  ),
  saveDraft(
    ar: 'حفظ المسودة',
    en: 'Save draft',
  ),
  deleteDraft(
    ar: 'حذف المسودة',
    en: 'Delete draft',
  ),
  post(
    ar: 'ترحيل الفاتورة',
    en: 'Post invoice',
  ),
  postConfirmTitle(
    ar: 'تأكيد ترحيل الفاتورة',
    en: 'Confirm invoice posting',
  ),
  postConfirmMessage(
    ar: 'سيُحدّث الترحيل المخزون ورصيد المورد ولا يمكن تعديل الفاتورة بعده.',
    en: 'Posting updates stock and supplier balance; the invoice cannot be edited afterwards.',
  ),
  payNow(
    ar: 'الدفع عند الاستلام',
    en: 'Pay on receipt',
  ),
  onCredit(
    ar: 'على الحساب',
    en: 'On credit',
  ),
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
  noResults(
    ar: 'لا توجد فواتير',
    en: 'No invoices found',
  ),
  saved(
    ar: 'تم حفظ المسودة',
    en: 'Draft saved',
  ),
  deleted(
    ar: 'تم حذف المسودة',
    en: 'Draft deleted',
  ),
  postedMessage(
    ar: 'تم ترحيل الفاتورة',
    en: 'Invoice posted',
  ),
  required(
    ar: 'هذا الحقل مطلوب',
    en: 'This field is required',
  ),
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
  duplicateInvoiceNumber(
    ar: 'رقم فاتورة المورد مستخدم مسبقاً لهذا المورد.',
    en: 'This supplier invoice number is already in use for this supplier.',
  ),

   partialSave(
    ar: 'حُفظ جزء من التعديل. راجع المسودة المعاد تحميلها قبل المتابعة.',
    en: 'Part of the edit was saved. Review the reloaded draft before continuing.',
  ),

   saveNeedsReload(
    ar: 'تعذّر التحقق من حالة الحفظ. أعد تحميل المسودة قبل المحاولة مجدداً.',
    en: 'The saved state could not be verified. Reload the draft before retrying.',
  ),

   systemId(
    ar: 'المعرّف',
    en: 'ID',
  ),

   paymentState(
    ar: 'حالة الدفع',
    en: 'Payment status',
  ),

   documentState(
    ar: 'حالة المستند',
    en: 'Document status',
  ),

   readDetails(
    ar: 'عرض التفاصيل',
    en: 'View details',
  ),

   cancelled(
    ar: 'ملغاة',
    en: 'Cancelled',
  ),

   dateFrom(
    ar: 'من تاريخ',
    en: 'From date',
  ),

   dateTo(
    ar: 'إلى تاريخ',
    en: 'To date',
  ),

   totalBase(
    ar: 'الإجمالي بالعملة الأساسية',
    en: 'Total in base currency',
  ),

   details(
    ar: 'تفاصيل الفاتورة',
    en: 'Invoice details',
  ),

   notes(
    ar: 'ملاحظات',
    en: 'Notes',
  ),

   readOnly(
    ar: 'عرض المستند للقراءة فقط',
    en: 'Read-only document view',
  ),

   noLines(
    ar: 'لا توجد بنود',
    en: 'No invoice items',
  ),

   emptyDescription(
    ar: 'لم يُعثر على فواتير ضمن الاختيار الحالي.',
    en: 'No invoices match the current selection.',
  ),

   variantId(
    ar: 'معرّف المتغير',
    en: 'Variant ID',
  ),

   warehouseId(
    ar: 'معرّف المستودع',
    en: 'Warehouse ID',
  ),

   branchId(
    ar: 'معرّف الفرع',
    en: 'Branch ID',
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
