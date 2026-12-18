import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductTypesKeys implements AppKey {
  title(ar: 'أنواع المنتجات', en: 'Product types'),
  hubDescription(
    ar: 'تعريف أنواع المنتجات وربطها بإعدادات المقاسات والخصائص.',
    en: 'Define product types and connect their size and attribute settings.',
  ),
  add(ar: 'إضافة نوع منتج', en: 'Add product type'),
  edit(ar: 'تعديل نوع المنتج', en: 'Edit product type'),
  nameLabel(ar: 'اسم النوع', en: 'Type name'),
  codeLabel(ar: 'الرمز', en: 'Code'),
  descriptionLabel(ar: 'الوصف', en: 'Description'),
  sortOrderLabel(ar: 'ترتيب العرض', en: 'Display order'),
  activeOnCreate(ar: 'نشط عند الإنشاء', en: 'Active on create'),
  active(ar: 'نشط', en: 'Active'),
  inactive(ar: 'موقوف', en: 'Inactive'),
  status(ar: 'الحالة', en: 'Status'),
  sortByName(ar: 'الاسم', en: 'Name'),
  sortByOrder(ar: 'ترتيب العرض', en: 'Display order'),
  sortByUsage(ar: 'الاستخدام', en: 'Usage'),
  usageSortUnavailable(
    ar: 'الفرز حسب الاستخدام غير متاح مؤقتاً.',
    en: 'Sorting by usage is temporarily unavailable.',
  ),
  bulkActivate(ar: 'تفعيل المحدد', en: 'Activate selected'),
  bulkDeactivate(ar: 'إيقاف المحدد', en: 'Deactivate selected'),
  allStatuses(ar: 'كل الحالات', en: 'All statuses'),
  searchHint(ar: 'ابحث باسم النوع أو رمزه', en: 'Search by type name or code'),
  products(ar: 'المنتجات', en: 'Products'),
  productsCount(ar: '{count} منتج', en: '{count} products'),
  sizeGroups(ar: 'مجموعات المقاسات', en: 'Size groups'),
  sizeGroupsCount(ar: '{count} مجموعة', en: '{count} groups'),
  sizeSystem(ar: 'نظام المقاسات', en: 'Size system'),
  dataType(ar: 'نوع البيانات', en: 'Data type'),
  attributes(ar: 'الخصائص', en: 'Attributes'),
  attributesCount(ar: '{count} خاصية', en: '{count} attributes'),
  optionSets(ar: 'مجموعات الخيارات', en: 'Option sets'),
  optionSetsCount(ar: '{count} مجموعة', en: '{count} option sets'),
  careInstructions(ar: 'تعليمات العناية', en: 'Care instructions'),
  careInstructionsCount(ar: '{count} تعليمات', en: '{count} instructions'),
  careType(ar: 'نوع العناية', en: 'Care type'),
  optional(ar: 'اختيارية', en: 'Optional'),
  noCareInstructions(
    ar: 'لا توجد تعليمات عناية مرتبطة بهذا النوع',
    en: 'No care instructions linked to this type',
  ),
  noCareInstructionsDescription(
    ar: 'لم تُربط أي تعليمات عناية بهذا النوع بعد.',
    en: 'No care instructions have been linked to this product type yet.',
  ),
  addCareInstruction(ar: 'ربط تعليمة عناية', en: 'Link care instruction'),
  noCareInstructionOptionsDescription(
    ar: 'أضف تعليمات العناية من شاشة تعليمات العناية أولاً، ثم ارجع لربطها بهذا النوع.',
    en: 'Create care instructions in the Care Instructions screen first, then return to link them to this type.',
  ),
  noAttributesDefinedDescription(
    ar: 'عرّف الخصائص في قسم الخصائص أولاً قبل ربطها بنوع المنتج.',
    en: 'Define attributes in the Attributes section before linking them to this product type.',
  ),
  noSizeGroupOptionsDescription(
    ar: 'لا توجد مجموعات مقاسات نشطة متاحة. أنشئ مجموعة مقاسات وفعّلها أولاً.',
    en: 'No active size groups are available. Create and activate a size group first.',
  ),
  noOptionSetOptionsDescription(
    ar: 'لا توجد مجموعات خيارات نشطة متاحة. أنشئ مجموعة خيارات وفعّلها أولاً.',
    en: 'No active option sets are available. Create and activate an option set first.',
  ),
  noCareInstructionOptions(
    ar: 'لا توجد تعليمات عناية نشطة غير مرتبطة. أضف تعليمات من قسم تعليمات العناية أولاً.',
    en: 'No active unlinked care instructions. Add care instructions in the Care Instructions section first.',
  ),
  moveCareInstructionUp(ar: 'نقل لأعلى', en: 'Move up'),
  moveCareInstructionDown(ar: 'نقل لأسفل', en: 'Move down'),
  moveAttributeUp(ar: 'نقل الخاصية لأعلى', en: 'Move attribute up'),
  moveAttributeDown(ar: 'نقل الخاصية لأسفل', en: 'Move attribute down'),
  moveOptionSetUp(ar: 'نقل مجموعة الخيارات لأعلى', en: 'Move option set up'),
  moveOptionSetDown(
    ar: 'نقل مجموعة الخيارات لأسفل',
    en: 'Move option set down',
  ),
  nextAddSettings(ar: 'إعدادات الإضافة التالية', en: 'Next addition settings'),
  noAttributesDefined(
    ar: 'لا توجد خصائص معرفة في النظام. عرّف الخصائص أولاً من قسم الخصائص.',
    en: 'No attributes are defined in the system. Define attributes in the Attributes section first.',
  ),
  noSizeGroupOptions(
    ar: 'لا توجد مجموعات مقاسات نشطة متاحة للربط.',
    en: 'No active size groups are available to link.',
  ),
  noOptionSetOptions(
    ar: 'لا توجد مجموعات خيارات نشطة متاحة للربط.',
    en: 'No active option sets are available to link.',
  ),
  basics(ar: 'البيانات الأساسية', en: 'Basic information'),
  noDescription(ar: 'لا يوجد وصف', en: 'No description'),
  editBasics(ar: 'تعديل البيانات', en: 'Edit details'),
  duplicateTitle(ar: 'نسخ نوع المنتج', en: 'Duplicate product type'),
  copySuffix(ar: 'نسخة', en: 'Copy'),
  copyFailed(
    ar: 'تعذر نسخ جميع ارتباطات نوع المنتج، وتم التراجع عن النسخة الجديدة.',
    en: 'Could not copy all product type relationships; the new copy was rolled back.',
  ),
  copyRollbackFailed(
    ar: 'فشل نسخ الارتباطات وتعذر إكمال التراجع. راجع نوع المنتج الجديد يدوياً قبل المتابعة.',
    en: 'Relationship copy failed and rollback was incomplete. Review the new product type manually before continuing.',
  ),
  updatedAt(ar: 'آخر تحديث', en: 'Last updated'),
  empty(ar: 'لا توجد أنواع منتجات بعد', en: 'No product types yet'),
  emptyDescription(
    ar: 'أضف نوع المنتج قبل إنشاء المنتجات وربط إعداداتها.',
    en: 'Add a product type before creating products and configuring their settings.',
  ),
  noResults(ar: 'لا توجد نتائج مطابقة', en: 'No matching product types'),
  noResultsDescription(
    ar: 'غيّر عبارة البحث أو فلتر الحالة ثم حاول مجدداً.',
    en: 'Change the search term or status filter and try again.',
  ),
  loadError(
    ar: 'تعذر تحميل أنواع المنتجات',
    en: 'Could not load product types',
  ),
  required(ar: 'هذا الحقل مطلوب', en: 'This field is required'),
  nameTooLong(
    ar: 'يجب ألا يتجاوز الاسم 150 حرفاً.',
    en: 'Name must be 150 characters or fewer.',
  ),
  codeTooLong(
    ar: 'يجب ألا يتجاوز الرمز 50 حرفاً.',
    en: 'Code must be 50 characters or fewer.',
  ),
  sortOrderInvalid(ar: 'أدخل عدداً صحيحاً.', en: 'Enter a whole number.'),
  codeLocked(
    ar: 'لا يمكن تغيير الرمز بعد استخدام النوع أو تعذر التحقق من ارتباطاته.',
    en: 'The code cannot change after use or when its references cannot be verified.',
  ),
  save(ar: 'حفظ', en: 'Save'),
  cancel(ar: 'إلغاء', en: 'Cancel'),
  delete(ar: 'حذف', en: 'Delete'),
  activate(ar: 'إعادة تفعيل', en: 'Reactivate'),
  deactivate(ar: 'إيقاف', en: 'Deactivate'),
  deleteTitle(ar: 'حذف نوع المنتج', en: 'Delete product type'),
  deleteMessage(
    ar: 'هل تريد حذف نوع المنتج {name}؟',
    en: 'Delete product type {name}?',
  ),
  deactivateTitle(ar: 'إيقاف نوع المنتج', en: 'Deactivate product type'),
  deactivateMessage(
    ar: 'سيبقى النوع والمنتجات الحالية مرتبطة به، ولن يظهر للاختيارات الجديدة.',
    en: 'The type and existing products remain linked; it will no longer be offered for new selections.',
  ),
  inUseTitle(ar: 'نوع المنتج مستخدم', en: 'Product type is in use'),
  deleteBlocked(
    ar: 'لا يمكن الحذف لأن النوع مستخدم أو تعذر التحقق من ارتباطاته. أوقفه بدلاً من ذلك.',
    en: 'Cannot delete while this type is in use or its relationships cannot be verified. Deactivate it instead.',
  ),
  inUseMessage(
    ar: 'لا يمكن حذف هذا النوع. يمكنك إيقافه بدلاً من ذلك.',
    en: 'This type cannot be deleted. You can deactivate it instead.',
  ),
  usageUnknown(ar: 'غير معروف', en: 'Unknown'),
  totalStats(ar: 'الكل', en: 'All'),
  activeStats(ar: 'النشطة', en: 'Active'),
  inactiveStats(ar: 'الموقوفة', en: 'Inactive'),
  unusedStats(ar: 'بلا منتجات', en: 'Without products'),
  saved(ar: 'تم حفظ نوع المنتج.', en: 'Product type saved.'),
  deleted(ar: 'تم حذف نوع المنتج.', en: 'Product type deleted.'),
  statusUpdated(ar: 'تم تحديث الحالة.', en: 'Status updated.'),
  detailTitle(ar: 'تفاصيل نوع المنتج', en: 'Product type details'),
  detailSubtitle(ar: '{name} · {code}', en: '{name} · {code}'),
  addSizeGroup(ar: 'ربط مجموعة مقاسات', en: 'Link size group'),
  addAttribute(ar: 'ربط خاصية', en: 'Link attribute'),
  quickAddAttribute(ar: 'إضافة خاصية جديدة', en: 'Add a new attribute'),
  manageAttributes(
    ar: 'إدارة الخصائص وإضافة خاصية جديدة',
    en: 'Manage attributes and add a new one',
  ),
  manageSizeSystems(
    ar: 'إدارة أنظمة القياس والمجموعات',
    en: 'Manage size systems and groups',
  ),
  addSizeGroupFromSystem(ar: 'إضافة مجموعة مقاسات', en: 'Add a size group'),
  chooseSizeSystem(ar: 'اختر نظام المقاسات', en: 'Choose a size system'),
  noActiveSizeSystems(
    ar: 'لا توجد أنظمة مقاسات نشطة. أضف نظاماً وفعّله أولاً.',
    en: 'No active size systems. Create and activate a system first.',
  ),
  noActiveSizeSystemsDescription(
    ar: 'أنشئ نظام مقاسات جديداً أو فعّل نظاماً موجوداً، ثم أعد المحاولة.',
    en: 'Create a size system or activate an existing one, then try again.',
  ),
  sizeSystemsLoadFailed(
    ar: 'تعذر تحميل أنظمة المقاسات.',
    en: 'Could not load size systems.',
  ),
  addOptionSet(ar: 'ربط مجموعة خيارات', en: 'Link option set'),
  manageOptionSets(
    ar: 'إدارة مجموعات الخيارات وإضافة مجموعة جديدة',
    en: 'Manage option sets and add a new one',
  ),
  manageCareInstructions(
    ar: 'إدارة تعليمات العناية وإضافة تعليمة جديدة',
    en: 'Manage care instructions and add a new one',
  ),
  addLink(ar: 'إضافة ربط', en: 'Add link'),
  searchLinks(ar: 'ابحث في الروابط', en: 'Search linked records'),
  clearSearch(ar: 'مسح البحث', en: 'Clear search'),
  selectedCount(ar: 'تم تحديد {count}', en: '{count} selected'),
  noMatchingLinks(
    ar: 'لا توجد نتائج مطابقة للبحث',
    en: 'No matching links found',
  ),
  deleteSelectedLinks(ar: 'حذف المحدد', en: 'Remove selected'),
  bulkRemoveTitle(ar: 'إزالة الروابط المحددة', en: 'Remove selected links'),
  bulkRemoveMessage(
    ar: 'سيتم إزالة {count} من سجلات الربط فقط، ولن تُحذف مجموعات المقاسات أو الخصائص أو مجموعات الخيارات الأصلية. هل تريد المتابعة؟',
    en: 'This removes {count} link records only. The original size groups, attributes, and option sets will not be deleted. Continue?',
  ),
  pageOf(ar: 'صفحة {page} من {pages}', en: 'Page {page} of {pages}'),
  previousPage(ar: 'الصفحة السابقة', en: 'Previous page'),
  nextPage(ar: 'الصفحة التالية', en: 'Next page'),
  removeLink(ar: 'إزالة الربط', en: 'Remove link'),
  isDefault(ar: 'افتراضية', en: 'Default'),
  notDefault(ar: 'غير افتراضية', en: 'Not default'),
  isRequired(ar: 'إلزامية', en: 'Required'),
  gender(ar: 'الجنس', en: 'Gender'),
  sortOrder(ar: 'الترتيب', en: 'Order'),
  noSizeGroups(
    ar: 'لا مجموعة مقاسات لهذا النوع',
    en: 'No size groups for this type',
  ),
  noSizeGroupsDescription(
    ar: 'أضف مجموعة مقاسات نشطة لربطها بنوع المنتج.',
    en: 'Add an active size group to link it to this product type.',
  ),
  noAttributes(ar: 'لا خصائص لهذا النوع', en: 'No attributes for this type'),
  noAttributesDescription(
    ar: 'أضف خاصية معرّفة إلى نوع المنتج من قائمة الخصائص.',
    en: 'Link a defined attribute to this product type from the Attributes list.',
  ),
  noOptionSets(
    ar: 'لا مجموعات خيارات لهذا النوع',
    en: 'No option sets for this type',
  ),
  noOptionSetsDescription(
    ar: 'أضف مجموعة خيارات نشطة لربطها بنوع المنتج.',
    en: 'Add an active option set to link it to this product type.',
  ),
  noAvailableOptions(
    ar: 'لا توجد خيارات نشطة متاحة للربط',
    en: 'No active options are available to link',
  ),
  removeLinkConfirmation(
    ar: 'سيُحذف صف الربط فقط ولن تتأثر المنتجات الموجودة. هل تريد المتابعة؟',
    en: 'Only the link row will be removed; existing products will not change. Continue?',
  ),
  publishedProductsWarning(
    ar: 'توجد منتجات منشورة مرتبطة بهذا النوع. إزالة ربط خاصية إلزامية لا تحذف قيم المنتجات المنشورة ولا توقف نشرها الحالي تلقائياً. يجب التحقق من سلوك تحقق الباك عند تعديل المنتج أو إعادة نشره قبل الاعتماد على هذا التغيير.',
    en: 'Published products use this type. Removing a required-attribute link does not delete their existing values or automatically unpublish them. Verify the backend validation behavior for later product edits or republishing before relying on this change.',
  ),
  busy(ar: 'جارٍ المعالجة', en: 'Processing'),
  retry(ar: 'إعادة المحاولة', en: 'Retry');

  const ProductTypesKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'producttypes.$name';
}
