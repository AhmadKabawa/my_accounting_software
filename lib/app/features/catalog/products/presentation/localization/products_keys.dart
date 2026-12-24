import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductsKeys implements AppKey {
  title(ar: 'المنتجات', en: 'Products'),
  totalProducts(ar: 'إجمالي المنتجات', en: 'Total products'),
  statsUnavailable(
    ar: 'تعذر تحميل بعض الإحصائيات',
    en: 'Some statistics could not be loaded',
  ),
  searchHint(
    ar: 'ابحث بالاسم أو رمز الموديل أو الباركود',
    en: 'Search by name, model code or barcode',
  ),
  productName(ar: 'المنتج', en: 'Product'),
  imageAlt(ar: 'صورة المنتج', en: 'Product image'),
  add(ar: 'منتج جديد', en: 'New product'),
  viewDetails(ar: 'عرض التفاصيل', en: 'View details'),
  copyProduct(ar: 'نسخ اسم المنتج', en: 'Copy product name'),
  copySelected(
    ar: 'نسخ أسماء المنتجات المحددة',
    en: 'Copy selected product names',
  ),
  sortByCreated(ar: 'تاريخ الإنشاء', en: 'Created date'),
  sortByUpdated(ar: 'آخر تحديث', en: 'Last updated'),
  createdAt(ar: 'تاريخ الإنشاء', en: 'Created'),
  updatedAt(ar: 'آخر تحديث', en: 'Updated'),
  modelCode(ar: 'رمز الموديل', en: 'Model code'),
  status(ar: 'الحالة', en: 'Status'),
  allStatuses(ar: 'كل الحالات', en: 'All statuses'),
  lookupError(
    ar: 'تعذر تحميل خيارات التصفية',
    en: 'Could not load filter options',
  ),
  brand(ar: 'الماركة', en: 'Brand'),
  productType(ar: 'نوع المنتج', en: 'Product type'),
  category(ar: 'التصنيف', en: 'Category'),
  variants(ar: 'المتغيرات', en: 'Variants'),
  colors(ar: 'الألوان', en: 'Colors'),
  unavailable(ar: 'غير متاح', en: 'Unavailable'),
  variantCountLabel(ar: 'المتغيرات: {count}', en: '{count} variants'),
  colorCountLabel(ar: 'الألوان: {count}', en: '{count} colors'),
  draft(ar: 'مسودة', en: 'Draft'),
  published(ar: 'منشور', en: 'Published'),
  archived(ar: 'مؤرشف', en: 'Archived'),
  empty(ar: 'لا توجد منتجات', en: 'No products'),
  emptyDescription(
    ar: 'ستظهر المنتجات هنا بعد إنشائها.',
    en: 'Products will appear here after they are created.',
  ),
  noResults(ar: 'لا توجد نتائج مطابقة', en: 'No matching products'),
  noResultsDescription(
    ar: 'غيّر عبارة البحث أو الفلاتر ثم حاول مجدداً.',
    en: 'Change the search term or filters and try again.',
  ),
  deleted(ar: 'تم حذف المنتج', en: 'Product deleted');

  const ProductsKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'products.$name';
}
