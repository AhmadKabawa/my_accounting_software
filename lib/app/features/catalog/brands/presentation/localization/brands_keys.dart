import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum BrandsKeys implements AppKey {
  title(ar: 'الماركات', en: 'Brands'),
  add(ar: 'إضافة ماركة', en: 'Add brand'),
  edit(ar: 'تعديل الماركة', en: 'Edit brand'),
  // `name` would shadow the enum value-name lookup used by the key getter.
  brandName(ar: 'اسم الماركة', en: 'Brand name'),
  slug(ar: 'المعرّف المختصر', en: 'Slug'),
  description(ar: 'الوصف', en: 'Description'),
  active(ar: 'فعّالة', en: 'Active'),
  inactive(ar: 'غير فعّالة', en: 'Inactive'),
  save(ar: 'حفظ', en: 'Save'),
  cancel(ar: 'إلغاء', en: 'Cancel'),
  delete(ar: 'حذف', en: 'Delete'),
  searchHint(ar: 'ابحث باسم الماركة أو المعرّف', en: 'Search by brand or slug'),
  empty(ar: 'لا توجد ماركات بعد', en: 'No brands yet'),
  emptyDescription(
    ar: 'أضف الماركات التي تستخدمها منتجات المتجر لتسهيل تنظيمها.',
    en: 'Add the brands used by your products to keep the catalog organized.',
  ),
  noResults(ar: 'لا توجد نتائج مطابقة', en: 'No matching brands'),
  noResultsDescription(
    ar: 'جرّب تغيير عبارة البحث أو حالة الماركة.',
    en: 'Try changing the search term or brand status.',
  ),
  loadError(ar: 'تعذر تحميل الماركات', en: 'Could not load brands'),
  saveError(
    ar: 'تعذر حفظ الماركة. تحقق من الاتصال والصلاحيات ثم حاول مجدداً.',
    en: 'Could not save the brand. Check your connection and permissions, then try again.',
  ),
  duplicateError(
    ar: 'اسم الماركة أو المعرّف المختصر مستخدم مسبقاً. اختر قيمة مختلفة.',
    en: 'The brand name or slug is already in use. Choose a different value.',
  ),
  deleteError(
    ar: 'تعذر حذف الماركة. قد تكون مرتبطة بسجلات أخرى أو لا تملك الصلاحية.',
    en: 'Could not delete the brand. It may be referenced by other records or you may lack permission.',
  ),
  slugRequired(
    ar: 'أدخل معرّفاً مختصراً باللغة الإنجليزية والأرقام والشرطة.',
    en: 'Enter a slug using English letters, numbers and hyphens.',
  ),
  slugLatinHint(
    ar: 'اكتب معرّفاً لاتينياً: أحرف إنجليزية وأرقام وشرطة',
    en: 'Enter a Latin identifier: English letters, numbers and hyphens.',
  ),
  regenerateSlug(ar: 'إعادة توليد من الاسم', en: 'Regenerate from name'),
  slugFormat(
    ar: 'استخدم أحرفاً إنجليزية صغيرة وأرقاماً، ويمكن الفصل بينها بشرطة (-).',
    en: 'Use lowercase English letters and numbers, separated by hyphens.',
  ),
  nameTooLong(
    ar: 'يجب ألا يتجاوز الاسم 150 حرفاً.',
    en: 'The name must be 150 characters or fewer.',
  ),
  slugTooLong(
    ar: 'يجب ألا يتجاوز المعرّف المختصر 150 حرفاً.',
    en: 'The slug must be 150 characters or fewer.',
  ),
  allStatuses(ar: 'كل الحالات', en: 'All statuses'),
  required(ar: 'هذا الحقل مطلوب', en: 'This field is required'),
  confirmDelete(ar: 'هل تريد حذف هذه الماركة؟', en: 'Delete this brand?'),
  status(ar: 'الحالة', en: 'Status'),
  identitySection(ar: 'هوية الماركة', en: 'Brand identity'),
  logoSection(ar: 'الشعار', en: 'Brand logo'),
  advanced(ar: 'خيارات متقدمة', en: 'Advanced'),
  detailsSection(ar: 'تفاصيل إضافية', en: 'Additional details'),
  editorSubtitle(
    ar: 'أدخل بيانات الماركة التي ستظهر عند ربطها بالمنتجات.',
    en: 'Enter the brand details used when assigning it to products.',
  ),
  productCount(ar: 'عدد المنتجات', en: 'Products'),
  productsLabel(ar: 'المنتجات: {count}', en: 'Products: {count}'),
  productsUnknown(ar: 'المنتجات: —', en: 'Products: —'),
  activate(ar: 'إعادة تفعيل', en: 'Reactivate'),
  deactivate(ar: 'إيقاف', en: 'Deactivate'),
  deactivateTitle(ar: 'إيقاف الماركة', en: 'Deactivate brand'),
  deactivateMessage(
    ar: 'سيتم إيقاف الماركة مع الاحتفاظ بها وسجلاتها.',
    en: 'This brand will be deactivated while keeping its record and references.',
  ),
  saved(ar: 'تم حفظ الماركة.', en: 'Brand saved.'),
  statusUpdated(ar: 'تم تحديث حالة الماركة.', en: 'Brand status updated.'),
  deleted(ar: 'تم حذف الماركة.', en: 'Brand deleted.'),
  sortByName(ar: 'الاسم', en: 'Name'),
  updatedAt(ar: 'آخر تحديث', en: 'Last updated'),
  sortByNewest(ar: 'الأحدث', en: 'Newest'),
  sortByUpdated(ar: 'آخر تحديث', en: 'Last updated'),
  activeOnCreate(ar: 'ماركة فعّالة', en: 'Active brand'),
  refresh(ar: 'تحديث البيانات', en: 'Refresh data'),
  sortByStatus(ar: 'الحالة', en: 'Status'),
  totalBrands(ar: 'إجمالي الماركات', en: 'Total brands'),
  activeBrands(ar: 'الماركات النشطة', en: 'Active brands'),
  inactiveBrands(ar: 'الماركات الموقوفة', en: 'Inactive brands'),
  brandsWithProducts(ar: 'ماركات بمنتجات', en: 'Brands with products'),
  brandsWithoutProducts(ar: 'ماركات بلا منتجات', en: 'Brands without products'),
  brandsWithProductsComingSoon(
    ar: 'ماركات بمنتجات · قريباً',
    en: 'Brands with products · Coming soon',
  ),
  brandsWithoutProductsComingSoon(
    ar: 'ماركات بلا منتجات · قريباً',
    en: 'Brands without products · Coming soon',
  ),
  uploadLogo(ar: 'رفع صورة', en: 'Upload image'),
  replaceLogo(ar: 'استبدال الصورة', en: 'Replace image'),
  removeLogo(ar: 'إزالة الشعار', en: 'Remove logo'),
  bulkActivate(ar: 'تفعيل المحدد', en: 'Activate selected'),
  bulkDeactivate(ar: 'إيقاف المحدد', en: 'Deactivate selected'),
  bulkDelete(ar: 'حذف المحدد', en: 'Delete selected'),
  bulkDeactivateTitle(
    ar: 'إيقاف الماركات المحددة',
    en: 'Deactivate selected brands',
  ),
  bulkDeactivateMessage(
    ar: 'سيتم إيقاف {count} ماركة مع الاحتفاظ بسجلاتها.',
    en: '{count} brands will be deactivated and retained.',
  ),
  bulkDeleteTitle(ar: 'حذف الماركات المحددة', en: 'Delete selected brands'),
  bulkDeleteMessage(
    ar: 'سيتم حذف {count} ماركة. الماركات المرتبطة بمنتجات لن تُحذف.',
    en: '{count} brands will be deleted. Brands linked to products will be skipped.',
  ),
  deleteDisabledReason(
    ar: 'لا يمكن حذف الماركة قبل التحقق من ارتباطها بالمنتجات وقواعد الأسعار وأهداف الخصم؛ أوقفها بدلاً من حذفها.',
    en: 'A brand cannot be deleted until product, price-rule and discount references are verified; deactivate it instead.',
  ),
  duplicate(ar: 'مضاعفة', en: 'Duplicate'),
  duplicateTitle(ar: 'مضاعفة ماركة', en: 'Duplicate brand'),
  duplicateSuffix(ar: '(نسخة)', en: '(Copy)'),
  statLabel(ar: '{label}: {value}', en: '{label}: {value}');

  const BrandsKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key =>
      this == BrandsKeys.brandName ? 'brands.name' : 'brands.$name';
}
