import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum CountriesKeys implements AppKey {
  title(ar: 'الدول', en: 'Countries'),
  breadcrumbTitle(ar: 'الدول', en: 'Countries'),
  add(ar: 'إضافة دولة', en: 'Add country'),
  addTitle(ar: 'إضافة دولة', en: 'Add country'),
  edit(ar: 'تعديل الدولة', en: 'Edit country'),
  countryName(ar: 'اسم الدولة', en: 'Country name'),
  code(ar: 'رمز الدولة', en: 'Country code'),
  status(ar: 'الحالة', en: 'Status'),
  active(ar: 'فعّالة', en: 'Active'),
  inactive(ar: 'موقوفة', en: 'Inactive'),
  allStatuses(ar: 'كل الحالات', en: 'All statuses'),
  searchHint(
    ar: 'ابحث باسم الدولة أو الرمز',
    en: 'Search by country name or code',
  ),
  save(ar: 'حفظ', en: 'Save'),
  cancel(ar: 'إلغاء', en: 'Cancel'),
  required(ar: 'هذا الحقل مطلوب', en: 'This field is required'),
  nameTooLong(
    ar: 'يجب ألا يتجاوز الاسم 100 حرف',
    en: 'Name must be at most 100 characters',
  ),
  codeFormat(
    ar: 'رمز الدولة مطلوب ويجب ألا يتجاوز 3 أحرف',
    en: 'Country code is required and must be at most 3 characters',
  ),
  codeTooLong(
    ar: 'يجب ألا يتجاوز الرمز 3 أحرف',
    en: 'Code must be at most 3 characters',
  ),
  empty(ar: 'لا توجد دول', en: 'No countries yet'),
  emptyDescription(
    ar: 'أضف الدول المتاحة في بيانات الكتالوج.',
    en: 'Add countries available in catalog data.',
  ),
  noResults(ar: 'لا توجد نتائج مطابقة', en: 'No matching countries'),
  noResultsDescription(
    ar: 'جرّب تغيير البحث أو الفلاتر.',
    en: 'Try changing the search or filters.',
  ),
  loadError(ar: 'تعذر تحميل الدول', en: 'Could not load countries'),
  saved(ar: 'تم حفظ الدولة', en: 'Country saved'),
  deleted(ar: 'تم حذف الدولة', en: 'Country deleted'),
  statusUpdated(ar: 'تم تحديث حالة الدولة', en: 'Country status updated'),
  delete(ar: 'حذف', en: 'Delete'),
  deleteTitle(ar: 'حذف الدولة', en: 'Delete country'),
  deleteMessage(ar: 'هل تريد حذف الدولة {name}؟', en: 'Delete country {name}?'),
  activate(ar: 'تفعيل', en: 'Activate'),
  deactivate(ar: 'إيقاف', en: 'Deactivate'),
  deactivateTitle(ar: 'إيقاف الدولة', en: 'Deactivate country'),
  deactivateMessage(
    ar: 'سيتم إيقاف الدولة مع الاحتفاظ بسجلها.',
    en: 'The country will be deactivated while keeping its record.',
  ),
  bulkActivate(ar: 'تفعيل المحدد', en: 'Activate selected'),
  bulkDeactivate(ar: 'إيقاف المحدد', en: 'Deactivate selected'),
  bulkDeactivateTitle(
    ar: 'إيقاف الدول المحددة',
    en: 'Deactivate selected countries',
  ),
  bulkDeactivateMessage(
    ar: 'سيتم إيقاف الدول المحددة.',
    en: 'Selected countries will be deactivated.',
  ),
  duplicateError(
    ar: 'رمز الدولة مستخدم مسبقاً',
    en: 'Country code already exists',
  );

  const CountriesKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key =>
      this == CountriesKeys.countryName ? 'countries.name' : 'countries.$name';
}
