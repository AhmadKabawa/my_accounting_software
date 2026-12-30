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
  searchProduct(ar: 'ابحث بالاسم أو رمز الموديل', en: 'Search name or model code'),
  browse(ar: 'دليل المنتجات', en: 'Product catalog'),
  basket(ar: 'بنود الفاتورة', en: 'Invoice lines'),
  resetFilters(ar: 'مسح الفلاتر', en: 'Reset filters'),
  moreProducts(ar: 'عرض المزيد', en: 'Load more'),
  noProducts(ar: 'لا توجد منتجات مطابقة', en: 'No matching products'),
  productCount(ar: 'المعروض {count}', en: '{count} shown'),
  inInvoice(ar: 'في الفاتورة', en: 'In invoice'),
  chooseCurrency(
    ar: 'اختر عملة الفاتورة قبل إدخال التكاليف.',
    en: 'Choose an invoice currency before entering costs.',
  ),
  applyTo(ar: 'تطبيق الكمية والتكلفة على', en: 'Apply quantity and cost to'),
  everyVariant(ar: 'كل المتغيرات', en: 'All variants'),
  byColor(ar: 'اللون · {name}', en: 'Color · {name}'),
  bySize(ar: 'القياس · {name}', en: 'Size · {name}'),
  selectedVariants(ar: 'متغيرات محددة', en: 'Selected variants'),
  pickVariants(ar: 'اختر متغيراً أو أكثر', en: 'Select one or more variants'),
  filledVariants(
    ar: 'متغيرات بكمية موجبة {count}',
    en: 'Variants with a positive quantity · {count}',
  ),
  applyBoth(ar: 'تطبيق القيمتين', en: 'Apply both'),
  fillHint(
    ar: 'استخدم علامة الصح لتطبيق حقل واحد. تحل القيمة محل القيم السابقة في النطاق المحدد.',
    en: 'Use the check mark for one field. Applying replaces values in the selected scope.',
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
  manualRate(
    ar: 'إدخال سعر الصرف يدوياً',
    en: 'Enter the exchange rate manually',
  ),
  rateApproved(
    ar: 'آخر سعر معتمد بتاريخ {date}. يتحدث مع تاريخ الفاتورة.',
    en: 'Latest approved rate dated {date}. Follows the invoice date.',
  ),
  rateManual(
    ar: 'سعر يدوي لهذه الفاتورة، لا يتغير تلقائياً.',
    en: 'Manual rate for this invoice; it does not change by itself.',
  ),
  rateRequired(
    ar: 'أدخل سعر الصرف: لا يمكن الحفظ بدونه.',
    en: 'Enter the exchange rate: saving needs it.',
  ),
  estimatedBaseTotal(
    ar: 'الإجمالي بالعملة الأساسية (تقديري)',
    en: 'Base currency total (estimate)',
  ),
  moveLinesTitle(ar: 'تغيير مستودع البنود', en: 'Move the lines'),
  moveLinesMessage(
    ar: 'هل تنقل كل البنود المضافة إلى هذا المستودع أيضاً؟',
    en: 'Move all added lines to this warehouse too?',
  ),
  changeCurrencyTitle(ar: 'تغيير العملة', en: 'Change currency'),
  changeCurrencyMessage(
    ar: 'أسعار البنود تبقى بنفس الأرقام ولا تُحوَّل. راجعها بعد التغيير.',
    en: 'Line costs keep the same numbers and are not converted. Review them.',
  ),
  brand(ar: 'الماركة', en: 'Brand'),
  productType(ar: 'نوع المنتج', en: 'Product type'),
  variantDetails(ar: 'تفاصيل المتغيرات', en: 'Variant details'),
  hideVariantDetails(ar: 'إخفاء تفاصيل المتغيرات', en: 'Hide variant details'),
  fillValues(ar: 'الكمية والتكلفة', en: 'Quantity and cost'),
  costCurrency(
    ar: 'عملة تكلفة الوحدة: {currency}',
    en: 'Unit cost currency: {currency}',
  ),
  receivingSection(ar: 'الاستلام', en: 'Receiving'),
  variantMatrix(ar: 'إدخال القيم حسب المتغير', en: 'Edit values by variant'),
  variantMatrixHint(
    ar: 'اختر الكمية أو تكلفة الوحدة، ثم عدّل الخلية. الخلايا غير المتاحة لا تقبل الإدخال.',
    en: 'Choose quantity or unit cost, then edit a cell. Unavailable combinations cannot be edited.',
  ),
  variantWarehouses(ar: 'مستودعات المتغيرات', en: 'Warehouses by variant'),
  variantWarehousesHint(
    ar: 'غيّر المستودع هنا فقط للمتغيرات التي تُستلم في مستودع مختلف.',
    en: 'Change the warehouse here for variants received somewhere else.',
  ),
  noVariantsDescription(
    ar: 'أغلق المحرر واختر منتجاً له متغيرات فعالة.',
    en: 'Close this editor and choose a product with active variants.',
  ),
  variesByVariant(ar: 'تختلف حسب المتغير', en: 'Varies by variant'),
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
