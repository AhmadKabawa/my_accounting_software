import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum PartyKeys implements AppKey {
  resumePayment(ar: 'استُعيد سند غير مؤكد. راجع البيانات قبل تأكيد الترحيل.', en: 'Unconfirmed voucher recovered. Review before confirming posting.'),
  suggestCode(ar: 'اقتراح رمز جديد', en: 'Suggest a new code'),
  paySupplier(ar: 'دفعة', en: 'Pay supplier'),
  collectCustomer(ar: 'تحصيل', en: 'Collect payment'),
  suppliers(ar: 'الموردون', en: 'Suppliers'),
  customers(ar: 'الزبائن', en: 'Customers'),
  overviewGroup(ar: 'إدارة الأطراف', en: 'Party management'),
  overviewSubtitle(
    ar: 'إدارة الزبائن والموردين وبيانات التعامل معهم.',
    en: 'Manage customers, suppliers and their business details.',
  ),
  overviewSearch(ar: 'بحث في الأطراف', en: 'Search parties'),
  overviewSearchHint(ar: 'ابحث عن قسم أو وظيفة', en: 'Search party areas'),
  overviewNoResults(ar: 'لا توجد أقسام مطابقة', en: 'No matching party areas'),
  customersDescription(
    ar: 'استعرض بيانات الزبائن وأدر أدوارهم ومعلومات التواصل.',
    en: 'Browse customers and manage their roles and contact details.',
  ),
  suppliersDescription(
    ar: 'استعرض بيانات الموردين وأدر أدوارهم ومعلومات التواصل.',
    en: 'Browse suppliers and manage their roles and contact details.',
  ),
  newSupplier(ar: 'مورد جديد', en: 'New supplier'),
  newCustomer(ar: 'زبون جديد', en: 'New customer'),
  details(ar: 'التفاصيل', en: 'Details'),
  edit(ar: 'تعديل', en: 'Edit'),
  partyName(ar: 'اسم الطرف', en: 'Party name'),
  company(ar: 'اسم الشركة', en: 'Company'),
  personType(ar: 'شخص', en: 'Person'),
  companyType(ar: 'شركة', en: 'Company'),
  type(ar: 'النوع', en: 'Type'),
  phone(ar: 'الهاتف', en: 'Phone'),
  whatsapp(ar: 'واتساب', en: 'WhatsApp'),
  email(ar: 'البريد', en: 'Email'),
  address(ar: 'العنوان', en: 'Address'),
  code(ar: 'الرمز', en: 'Code'),
  terms(ar: 'أيام السداد', en: 'Payment terms (days)'),
  termsHint(
    ar: 'عدد الأيام المتفق عليها قبل استحقاق سداد فاتورة المورد.',
    en: 'Agreed number of days before a supplier invoice becomes due.',
  ),
  currency(ar: 'العملة', en: 'Currency'),
  defaultCurrency(ar: 'العملة الافتراضية', en: 'Default currency'),
  credit(ar: 'حد الائتمان', en: 'Credit limit'),
  creditHint(
    ar: 'الحد الأعلى للائتمان المسموح للزبون؛ يفسر بعملة الحساب المحددة.',
    en: 'Maximum credit allowed for this customer, interpreted in the selected account currency.',
  ),
  priceList(ar: 'قائمة الأسعار الافتراضية', en: 'Default price list'),
  baseInfo(ar: 'البيانات الأساسية', en: 'Basic information'),
  roleInfo(ar: 'بيانات الدور', en: 'Role information'),
  newParty(ar: 'طرف جديد', en: 'New party'),
  existingParty(ar: 'تحويل طرف قائم', en: 'Convert existing party'),
  chooseParty(ar: 'اختر طرفاً', en: 'Select a party'),
  phoneSearch(
    ar: 'بحث بالهاتف أو الاسم أو الرمز',
    en: 'Search by phone, name or code',
  ),
  supplierSearch(
    ar: 'بحث بالشركة أو الهاتف أو الاسم أو الرمز',
    en: 'Search by company, phone, name or code',
  ),
  all(ar: 'الكل', en: 'All'),
  active(ar: 'فعّال', en: 'Active'),
  inactive(ar: 'معطّل', en: 'Inactive'),
  activate(ar: 'تفعيل', en: 'Activate'),
  deactivate(ar: 'تعطيل', en: 'Deactivate'),
  statusUpdated(ar: 'تم تحديث الحالة', en: 'Status updated'),
  bulkActivate(ar: 'تفعيل المحدد', en: 'Activate selected'),
  bulkDeactivate(ar: 'تعطيل المحدد', en: 'Deactivate selected'),
  bulkDeactivateTitle(
    ar: 'تعطيل الأطراف المحددة',
    en: 'Deactivate selected roles',
  ),
  bulkDeactivateMessage(
    ar: 'سيتم تعطيل {count} من الأدوار المحددة فقط.',
    en: 'Deactivate {count} selected roles only.',
  ),
  removeAddress(ar: 'إزالة العنوان من المسودة', en: 'Remove draft address'),
  confirmActive(
    ar: 'سيُغيّر حالة هذا الدور فقط، دون الأدوار الأخرى للطرف.',
    en: 'Only this party role will change, not its other roles.',
  ),
  readOnly(ar: 'قراءة فقط', en: 'Read only'),
  noResults(ar: 'لا توجد نتائج مطابقة', en: 'No matching results'),
  emptyDescription(
    ar: 'غيّر البحث أو الفلاتر أو أضف طرفاً عند توفر الصلاحية.',
    en: 'Change search or filters, or add a party if permitted.',
  ),
  emptySuppliers(ar: 'لا موردين', en: 'No suppliers'),
  emptyCustomers(ar: 'لا زبائن', en: 'No customers'),
  unavailableParty(
    ar: 'بيانات الطرف غير متاحة',
    en: 'Party details unavailable',
  ),
  balance(ar: 'الرصيد', en: 'Balance'),
  status(ar: 'الحالة', en: 'Status'),
  balanceFilter(ar: 'اتجاه الرصيد', en: 'Balance direction'),
  owes(ar: 'عليه لنا', en: 'Owes us'),
  owed(ar: 'له علينا', en: 'We owe'),
  balanceFilterScope(
    ar: 'حسب صلاحياتك ولكل عملة؛ غياب الرصيد ليس صفراً. المبالغ بانتظار التحقق.',
    en: 'Scoped per currency; missing balances are not zero. Amounts pending access verification.',
  ),
  balanceUnavailable(
    ar: 'بانتظار توثيق دلالة الرصيد (B-75)',
    en: 'Balance convention pending (B-75)',
  ),
  debit(ar: 'إجمالي المدين', en: 'Total debit'),
  creditTotal(ar: 'إجمالي الدائن', en: 'Total credit'),
  noBalance(ar: 'لا أرصدة مقروءة', en: 'No readable balances'),
  addresses(ar: 'العناوين', en: 'Addresses'),
  addAddress(ar: 'إضافة عنوان', en: 'Add address'),
  addressLabel(ar: 'التسمية', en: 'Label'),
  city(ar: 'المدينة', en: 'City'),
  defaultAddress(ar: 'عنوان افتراضي', en: 'Default address'),
  noAddresses(ar: 'لا عناوين', en: 'No addresses'),
  addressAfterSave(
    ar: 'أضف العناوين بعد حفظ سجل الزبون.',
    en: 'Add addresses after saving the customer record.',
  ),
  notes(ar: 'ملاحظات المورد', en: 'Supplier notes'),
  addNote(ar: 'ملاحظة جديدة', en: 'New note'),
  note(ar: 'الملاحظة', en: 'Note'),
  missingItem(ar: 'صنف ناقص', en: 'Missing item'),
  wrongColor(ar: 'لون خطأ', en: 'Wrong color'),
  invoiceIssue(ar: 'مشكلة فاتورة', en: 'Invoice issue'),
  invoice(ar: 'فاتورة الشراء', en: 'Purchase invoice'),
  open(ar: 'مفتوحة', en: 'Open'),
  resolved(ar: 'محلولة', en: 'Resolved'),
  resolve(ar: 'حل الملاحظة', en: 'Resolve note'),
  reopen(ar: 'إعادة فتح', en: 'Reopen'),
  previous(ar: 'السابق', en: 'Previous'),
  next(ar: 'التالي', en: 'Next'),
  noNotes(ar: 'لا ملاحظات', en: 'No notes'),
  createdAt(ar: 'تاريخ الإنشاء', en: 'Created at'),
  resolvedAt(ar: 'تاريخ الحل', en: 'Resolved at'),
  invalid(
    ar: 'تحقق من الحقول المطلوبة والقيم المدخلة.',
    en: 'Check required fields and input values.',
  ),
  acknowledge(ar: 'راجعت البيانات المعادة', en: 'I reviewed the reloaded data'),
  partialReview(
    ar:
        'توقف الحفظ. راجع القيم المحفوظة قبل إعادة المحاولة؛ '
        'لن يُنشأ طرف جديد.',
    en:
        'Save stopped. Review saved values before retrying; '
        'a new party will not be created.',
  ),
  missingReload(
    ar: 'تعذر إعادة قراءة الطرف. أغلق النموذج وأعد فتح السجل.',
    en: 'Could not reload the party. Close and reopen the record.',
  ),
  finish(ar: 'إنهاء إنشاء الزبون', en: 'Finish customer creation'),
  completeCustomer(
    ar: 'متابعة إلى عناوين الزبون',
    en: 'Continue to customer addresses',
  ),
  goList(ar: 'العودة إلى القائمة', en: 'Back to list'),
  hiddenInvoice(
    ar: 'مرجع الفاتورة غير متاح بصلاحياتك؛ لا يمكن تعديل الملاحظة المرتبطة.',
    en: 'The invoice reference is not readable; the linked note cannot be edited.',
  ),
  unknownReference(ar: 'مرجع غير متاح', en: 'Reference unavailable'),
  dirty(
    ar: 'هل تريد مغادرة النموذج وإهمال التغييرات؟',
    en: 'Leave the form and discard changes?',
  );

  const PartyKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'parties.$name';
}
