import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum FabricTypesKeys implements AppKey {
  title(ar: 'أنواع الأقمشة', en: 'Fabric types'),
  add(ar: 'إضافة نوع قماش', en: 'Add fabric type'),
  edit(ar: 'تعديل نوع القماش', en: 'Edit fabric type'),
  fabricTypeName(ar: 'اسم نوع القماش', en: 'Fabric type name'),
  code(ar: 'الرمز', en: 'Code'),
  productsUsed(ar: 'المنتجات المرتبطة', en: 'Linked products'),
  category(ar: 'تصنيف القماش', en: 'Fabric category'),
  notSpecified(ar: 'غير محدد', en: 'Not specified'),
  knit(ar: 'محاك', en: 'Knit'),
  woven(ar: 'منسوج', en: 'Woven'),
  fleece(ar: 'وبر/فليس', en: 'Fleece'),
  description(ar: 'الوصف', en: 'Description'),
  status(ar: 'الحالة', en: 'Status'),
  active(ar: 'فعال', en: 'Active'),
  inactive(ar: 'موقوف', en: 'Inactive'),
  allStatuses(ar: 'كل الحالات', en: 'All statuses'),
  searchHint(
    ar: 'ابحث باسم نوع القماش أو رمزه',
    en: 'Search by fabric type name or code',
  ),
  empty(ar: 'لا توجد أنواع أقمشة', en: 'No fabric types yet'),
  emptyDescription(
    ar: 'أضف أنواع الأقمشة المستخدمة في منتجاتك.',
    en: 'Add fabric types used in your products.',
  ),
  noResults(ar: 'لا توجد نتائج', en: 'No matching fabric types'),
  noResultsDescription(
    ar: 'غيّر البحث أو الفلاتر.',
    en: 'Change the search or filters.',
  ),
  deleted(ar: 'تم حذف نوع القماش.', en: 'Fabric type deleted.'),
  saved(ar: 'تم حفظ نوع القماش.', en: 'Fabric type saved.'),
  statusUpdated(ar: 'تم تحديث الحالة.', en: 'Status updated.'),
  save(ar: 'حفظ', en: 'Save'),
  cancel(ar: 'إلغاء', en: 'Cancel'),
  nameTooLong(
    ar: 'يجب ألا يتجاوز الاسم 100 حرف.',
    en: 'Name must be 100 characters or fewer.',
  ),
  codeTooLong(
    ar: 'يجب ألا يتجاوز الرمز 50 حرفاً.',
    en: 'Code must be 50 characters or fewer.',
  ),
  required(ar: 'هذا الحقل مطلوب', en: 'This field is required'),
  inUse(
    ar: 'لا يمكن حذف السجل لأنه مرتبط ببيانات أخرى.',
    en: 'This record is referenced by other data and cannot be deleted.',
  ),
  usageUnknown(
    ar: 'تعذر التحقق من استخدام نوع القماش؛ تم تعطيل الحذف حفاظاً على البيانات.',
    en: 'Fabric type usage could not be verified; deletion is disabled to protect data.',
  ),
  duplicateError(
    ar: 'رمز نوع القماش مستخدم مسبقاً.',
    en: 'This fabric type code is already in use.',
  ),
  saveError(ar: 'تعذر حفظ نوع القماش.', en: 'Could not save fabric type.'),
  activate(ar: 'تفعيل', en: 'Activate'),
  deactivate(ar: 'إيقاف', en: 'Deactivate'),
  delete(ar: 'حذف', en: 'Delete'),
  bulkActivate(ar: 'تفعيل المحدد', en: 'Activate selected'),
  bulkDeactivate(ar: 'إيقاف المحدد', en: 'Deactivate selected'),
  bulkDelete(ar: 'حذف المحدد', en: 'Delete selected'),
  bulkDeactivateTitle(
    ar: 'إيقاف السجلات المحددة',
    en: 'Deactivate selected records',
  ),
  bulkDeactivateMessage(
    ar: 'سيتم إيقاف {count} سجل مع الاحتفاظ بها.',
    en: '{count} records will be deactivated and retained.',
  ),
  bulkDeleteTitle(ar: 'حذف السجلات المحددة', en: 'Delete selected records'),
  bulkDeleteMessage(
    ar: 'سيتم حذف {count} سجل.',
    en: '{count} records will be deleted.',
  ),
  duplicate(ar: 'مضاعفة', en: 'Duplicate'),
  deleteTitle(ar: 'حذف نوع القماش', en: 'Delete fabric type'),
  deleteMessage(ar: 'هل تريد حذف {name}؟', en: 'Delete {name}?'),
  deactivateTitle(ar: 'إيقاف نوع القماش', en: 'Deactivate fabric type'),
  deactivateMessage(
    ar: 'سيتم إيقاف نوع القماش مع الاحتفاظ به.',
    en: 'The fabric type will be deactivated and retained.',
  ),
  sortByName(ar: 'الاسم', en: 'Name'),
  sortByStatus(ar: 'الحالة', en: 'Status'),
  sortByCode(ar: 'الرمز', en: 'Code');

  const FabricTypesKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'catalog.fabric_types.$name';
}
