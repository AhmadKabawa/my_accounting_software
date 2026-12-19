import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductBasicKeys implements AppKey {
  basicInfoTitle(ar: 'المعلومات الأساسية', en: 'Basic information'),
  basicInfoDescription(
    ar: 'بيانات تعريف المنتج الأساسية.',
    en: 'Core product identity fields.',
  ),
  catalogPlacementTitle(ar: 'مكان المنتج في الكتالوج', en: 'Catalog placement'),
  catalogPlacementDescription(
    ar: 'نوع المنتج والتصنيفات والأجناس المرتبطة به.',
    en: 'Product type, categories and genders.',
  ),
  advancedSettingsTitle(ar: 'إعدادات متقدمة', en: 'Advanced settings'),
  advancedSettingsDescription(
    ar: 'إعدادات التعريف المتقدمة للمنتج.',
    en: 'Advanced product definition settings.',
  ),
  nameLabel(ar: 'اسم المنتج', en: 'Product name'),
  modelCodeLabel(ar: 'رمز الموديل', en: 'Model code'),
  generateModelCode(ar: 'توليد', en: 'Generate'),
  modelCodeGenerateHint(
    ar: 'هذا اقتراح غير محجوز؛ يُخصَّص الرقم النهائي عند حفظ المنتج.',
    en: 'This is an unreserved suggestion; the final sequence is assigned when the product is saved.',
  ),
  productTypeLabel(ar: 'نوع المنتج', en: 'Product type'),
  productTypeDescription(
    ar: 'يحدد نوع المنتج الخصائص المتاحة ومجموعات المقاسات المرتبطة به.',
    en: 'Defines the available attributes and linked size groups for this product.',
  ),
  descriptionGroup(ar: 'الوصف', en: 'Description'),
  attributesGroup(ar: 'الخصائص', en: 'Attributes'),
  sizeGroupLabel(ar: 'مجموعة المقاسات', en: 'Size group'),
  sizeSelectionLabel(ar: 'المقاسات', en: 'Sizes'),
  brandLabel(ar: 'الماركة', en: 'Brand'),
  quickAddBrandLabel(ar: 'إضافة ماركة', en: 'Add brand'),
  productTypeSortName(ar: 'الاسم', en: 'Name'),
  productTypeSortCode(ar: 'الرمز', en: 'Code'),
  productTypeCodeFilter(ar: 'رمز النوع', en: 'Type code'),
  lookupCodeFilter(ar: 'توفر الرمز', en: 'Code availability'),
  lookupSortName(ar: 'الاسم', en: 'Name'),
  lookupSortCode(ar: 'الرمز', en: 'Code'),
  lookupHasCode(ar: 'له رمز', en: 'Has code'),
  lookupWithoutCode(ar: 'بدون رمز', en: 'No code'),
  categoryHierarchyFilter(ar: 'المستوى', en: 'Level'),
  categoryTopLevel(ar: 'تصنيف رئيسي', en: 'Top-level'),
  categorySubcategory(ar: 'تصنيف فرعي', en: 'Subcategory'),
  categorySortName(ar: 'اسم التصنيف', en: 'Category name'),
  categorySortPath(ar: 'المسار الهرمي', en: 'Hierarchy path'),
  brandCodeFilter(ar: 'الرمز', en: 'Code'),
  brandHasCode(ar: 'له رمز', en: 'Has code'),
  brandWithoutCode(ar: 'بدون رمز', en: 'No code'),
  brandSortName(ar: 'الاسم', en: 'Name'),
  brandSortCode(ar: 'الرمز', en: 'Code'),
  originCountryLabel(ar: 'بلد المنشأ', en: 'Country of origin'),
  descriptionLabel(ar: 'الوصف', en: 'Description'),
  descriptionTooLong(
    ar: 'الوصف يتجاوز الحد المسموح وهو 2000 حرف.',
    en: 'Description exceeds the 2000-character limit.',
  ),
  colorLabel(ar: 'اللون', en: 'Color'),
  unitLabel(ar: 'الوحدة', en: 'Unit'),
  slugLabel(ar: 'الرابط المختصر', en: 'Slug'),
  authenticityLabel(ar: 'حالة الأصالة', en: 'Authenticity'),
  original(ar: 'أصلي', en: 'Original'),
  nonOriginal(ar: 'غير أصلي', en: 'Non-original'),
  unknown(ar: 'غير محدد', en: 'Unknown'),
  categoriesLabel(ar: 'التصنيفات', en: 'Categories'),
  quickAddCountryLabel(ar: 'إضافة دولة', en: 'Add country'),
  quickAddCategoryLabel(ar: 'إضافة تصنيف', en: 'Add category'),
  quickAddGenderLabel(ar: 'إضافة جنس', en: 'Add gender'),
  categoriesChooseHint(ar: 'اختر التصنيفات', en: 'Choose categories'),
  primaryCategoryLabel(ar: 'التصنيف الأساسي', en: 'Primary category'),
  primaryCategoryRequired(
    ar: 'اختر تصنيفاً أساسياً من التصنيفات المختارة قبل الحفظ.',
    en: 'Choose a primary category from the selected categories before saving.',
  ),
  gendersLabel(ar: 'الأجناس', en: 'Genders'),
  ageGroupsLabel(ar: 'الفئات العمرية', en: 'Age groups'),
  seasonsLabel(ar: 'المواسم', en: 'Seasons'),
  collectionsLabel(ar: 'المجموعات', en: 'Collections'),
  sportsLabel(ar: 'الرياضات', en: 'Sports'),
  tagsLabel(ar: 'الوسوم', en: 'Tags'),
  materialsLabel(ar: 'الخامات', en: 'Materials'),
  fabricTypesLabel(ar: 'أنواع الأقمشة', en: 'Fabric types'),
  careInstructionsLabel(ar: 'تعليمات العناية', en: 'Care instructions'),
  quickAddAgeGroupLabel(ar: 'إضافة فئة عمرية', en: 'Add age group'),
  quickAddSeasonLabel(ar: 'إضافة موسم', en: 'Add season'),
  quickAddCollectionLabel(ar: 'إضافة مجموعة', en: 'Add collection'),
  quickAddSportLabel(ar: 'إضافة رياضة', en: 'Add sport'),
  quickAddTagLabel(ar: 'إضافة وسم', en: 'Add tag'),
  quickAddMaterialLabel(ar: 'إضافة خامة', en: 'Add material'),
  quickAddFabricTypeLabel(ar: 'إضافة نوع قماش', en: 'Add fabric type'),
  quickAddCareInstructionLabel(
    ar: 'إضافة تعليمات عناية',
    en: 'Add care instructions',
  ),
  typeLockedReason(
    ar: 'لا يمكن تغيير النوع لوجود متغيرات أو مجموعات خيارات مرتبطة بالمنتج.',
    en: 'The type is locked because variants or option values are linked to this product.',
  ),
  confirmTypeChangeTitle(ar: 'تغيير نوع المنتج؟', en: 'Change product type?'),
  confirmTypeChangeMessage(
    ar: 'سيؤدي تغيير النوع وحفظه إلى حذف {count} قيمة خاصية حالية. هل تريد المتابعة؟',
    en: 'Changing and saving the product type will delete {count} current attribute value(s). Continue?',
  ),
  nameRequired(ar: 'اسم المنتج مطلوب.', en: 'Product name is required.'),
  slugInvalid(
    ar: 'صيغة الرابط المختصر غير صالحة.',
    en: 'Slug format is invalid.',
  ),
  confirmTypeChangeAction(ar: 'تغيير النوع', en: 'Change type'),
  attributeCountFailed(
    ar: 'تعذر تحديد عدد قيم الخصائص المتأثرة. لم يتم تغيير النوع؛ أعد المحاولة.',
    en: 'Could not determine how many attribute values would be affected. The type was not changed; retry.',
  ),
  keepCurrentType(ar: 'إبقاء النوع الحالي', en: 'Keep current type'),
  lookupLoadFailed(ar: 'تعذر تحميل البيانات', en: 'Could not load data'),
  lookupRetry(ar: 'إعادة المحاولة', en: 'Retry');

  const ProductBasicKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.basic.$name';
}
