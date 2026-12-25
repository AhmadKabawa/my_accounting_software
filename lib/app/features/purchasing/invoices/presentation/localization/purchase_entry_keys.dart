import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum PurchaseEntryKeys implements AppKey {
  needCosts(
    ar: 'إنشاء وتعديل فاتورة الشراء يحتاج صلاحية عرض التكاليف.',
    en: 'Creating or editing a purchase invoice needs the cost view permission.',
  ),
  noRate(
    ar: 'لا يوجد سعر صرف معتمد في تاريخ الفاتورة. أضف سعراً واعتمده أو اختر تاريخاً آخر.',
    en: 'No approved rate exists for the invoice date. Add and approve a rate or choose another date.',
  ),
  exchangeRateReason(
    ar: 'سبب تعديل سعر الصرف',
    en: 'Reason for exchange-rate override',
  ),
  rateIsStale(
    ar: 'سعر الصرف المعتمد أقدم من الحد المسموح. تحقّق من السعر قبل الحفظ.',
    en: 'The approved exchange rate is older than the allowed age. Verify it before saving.',
  ),
  savedRateNeedsReview(
    ar: 'سعر الصرف المحفوظ لا يطابق السعر المعتمد. يلزم تصحيحه بصلاحية تعديل سعر الصرف قبل ترحيل الفاتورة.',
    en: 'The saved rate differs from the approved quote. A user with manual FX permission must correct it before posting.',
  ),
  newInvoice(
    ar: 'فاتورة شراء جديدة',
    en: 'New purchase invoice',
  ),
  editInvoice(
    ar: 'تعديل مسودة شراء',
    en: 'Edit purchase draft',
  ),
  edit(
    ar: 'تعديل الفاتورة',
    en: 'Edit invoice',
  ),
  headerSection(
    ar: 'بيانات الفاتورة',
    en: 'Invoice details',
  ),
  productsSection(
    ar: 'المنتجات',
    en: 'Products',
  ),
  receivingWarehouse(
    ar: 'مستودع الاستلام الافتراضي',
    en: 'Default receiving warehouse',
  ),
  notes(
    ar: 'ملاحظات',
    en: 'Notes',
  ),
  invoiceDiscount(
    ar: 'خصم على الفاتورة',
    en: 'Invoice discount',
  ),
  addProduct(
    ar: 'إضافة منتج',
    en: 'Add product',
  ),
  newProduct(
    ar: 'منتج جديد',
    en: 'New product',
  ),
  newSupplier(
    ar: 'مورد جديد',
    en: 'New supplier',
  ),
  noLinesTitle(
    ar: 'لا توجد منتجات بعد',
    en: 'No products yet',
  ),
  noLinesDescription(
    ar: 'اختر منتجاً ثم حدد الكمية والسعر والمستودع دفعة واحدة.',
    en: 'Pick a product, then set quantity, cost and warehouse at once.',
  ),
  removeProduct(
    ar: 'إزالة المنتج',
    en: 'Remove product',
  ),
  removeLine(
    ar: 'إزالة البند',
    en: 'Remove line',
  ),
  editProduct(
    ar: 'تعديل الكميات والأسعار',
    en: 'Edit quantities and costs',
  ),
  splitWarehouses(
    ar: 'هذا المنتج موزع على عدة مستودعات: احذف البنود أو أزل المنتج وأعد إضافته.',
    en: 'This product is split over warehouses: remove lines, or remove the product and add it again.',
  ),
  totalQuantity(
    ar: 'إجمالي الكمية',
    en: 'Total quantity',
  ),
  linesCount(
    ar: 'عدد البنود',
    en: 'Lines',
  ),
  incompleteForm(
    ar: 'أكمل المورد وسعر الصرف وسبب التعديل عند تغييره، وأضف منتجاً واحداً على الأقل.',
    en: 'Complete supplier and exchange rate, provide a reason for any override, and add at least one product.',
  ),
  variantsIncluded(
    ar: 'المتغيرات المشمولة: {count} من {total}',
    en: 'Included variants: {count} of {total}',
  ),
  variantsHint(
    ar: 'ألغِ تحديد المتغير الذي لا تريد إضافة أي بيانات له.',
    en: 'Unselect a variant to add no data for it.',
  ),
  variantsMissing(
    ar: 'متغيرات تنقصها بيانات صحيحة: {count}',
    en: 'Variants missing valid values: {count}',
  ),
  quantityBy(
    ar: 'الكمية على مستوى',
    en: 'Quantity set per',
  ),
  costBy(
    ar: 'التكلفة على مستوى',
    en: 'Cost set per',
  ),
  warehouseBy(
    ar: 'المستودع على مستوى',
    en: 'Warehouse set per',
  ),
  levelProduct(
    ar: 'المنتج',
    en: 'Product',
  ),
  levelColor(
    ar: 'اللون',
    en: 'Color',
  ),
  levelSize(
    ar: 'المقاس',
    en: 'Size',
  ),
  levelVariant(
    ar: 'المتغير',
    en: 'Variant',
  ),
  allVariants(
    ar: 'كل المتغيرات',
    en: 'All variants',
  ),
  addToInvoice(
    ar: 'إضافة إلى الفاتورة',
    en: 'Add to invoice',
  ),
  noVariants(
    ar: 'لا توجد متغيرات فعالة لهذا المنتج.',
    en: 'This product has no active variants.',
  ),
  deleteTitle(
    ar: 'حذف المسودة',
    en: 'Delete draft',
  ),
  deleteMessage(
    ar: 'ستُحذف المسودة وبنودها نهائياً.',
    en: 'The draft and its lines will be permanently deleted.',
  ),
  deleteFailed(
    ar: 'تعذّر حذف المسودة. أعد تحميل الفاتورة.',
    en: 'Could not delete the draft. Reload the invoice.',
  );

  const PurchaseEntryKeys({required this.ar, required this.en});

  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'purchasing.entry.$name';
}
