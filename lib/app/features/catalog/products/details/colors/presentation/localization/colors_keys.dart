import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductColorsKeys implements AppKey {
  paletteTitle(ar: 'ألوان المنتج', en: 'Product colors'),
  paletteDescription(
    ar: 'الألوان البسيطة والمركبة المرتبطة بالمنتج.',
    en: 'Simple and compound colors assigned to this product.',
  ),
  addColorTitle(ar: 'إضافة لون للمنتج', en: 'Add product color'),
  editColorTitle(ar: 'تعديل لون المنتج', en: 'Edit product color'),
  addColorDescription(
    ar: 'اختر لوناً بسيطاً أو أنشئ تركيبة متعددة الأجزاء.',
    en: 'Choose a simple color or create a multi-part composition.',
  ),
  nameLabel(ar: 'اسم لون المنتج', en: 'Product color name'),
  partNameLabel(ar: 'اسم الجزء', en: 'Part name'),
  referenceColorLabel(ar: 'اللون المرجعي', en: 'Reference color'),
  codeFilter(ar: 'وجود الرمز', en: 'Code availability'),
  withCode(ar: 'له رمز', en: 'With code'),
  withoutCode(ar: 'بلا رمز', en: 'Without code'),
  statusFilter(ar: 'الحالة', en: 'Status'),
  active(ar: 'فعال', en: 'Active'),
  sortName(ar: 'الاسم', en: 'Name'),
  sortCode(ar: 'الرمز', en: 'Code'),
  referenceRequired(
    ar: 'اختر لوناً مرجعياً لكل مكوّن.',
    en: 'Choose a reference color for every component.',
  ),
  percentageLabel(ar: 'النسبة المئوية', en: 'Percentage'),
  addSimpleColor(ar: 'لون بسيط', en: 'Simple color'),
  addCompositeColor(ar: 'لون مركّب', en: 'Composite color'),
  addPart(ar: 'إضافة جزء', en: 'Add part'),
  duplicatePart(ar: 'تكرار الجزء', en: 'Repeat part'),
  addComponent(ar: 'إضافة لون للجزء', en: 'Add color to part'),
  removePart(ar: 'إزالة الجزء', en: 'Remove part'),
  removeComponent(ar: 'إزالة المكوّن', en: 'Remove component'),
  makePrimary(ar: 'تعيين كأساسي', en: 'Set as primary'),
  primary(ar: 'أساسي', en: 'Primary'),
  simple(ar: 'بسيط', en: 'Simple'),
  composite(ar: 'مركّب', en: 'Composite'),
  inactive(ar: 'غير فعال', en: 'Inactive'),
  inactivePreserved(
    ar: 'هذا مكوّن تاريخي غير فعال؛ يُحفظ كما هو ما لم تختر لوناً مرجعياً فعالاً بديلاً.',
    en: 'This historical inactive component is preserved unchanged unless you choose an active replacement.',
  ),
  usedByVariant(
    ar: 'مرتبط بمتغير ولا يمكن إزالته.',
    en: 'Linked to a variant and cannot be removed.',
  ),
  removeConfirmTitle(ar: 'إزالة لون المنتج', en: 'Remove product color'),
  removeConfirmMessage(
    ar: 'سيُحذف اللون من تعريف المنتج عند الحفظ إذا لم يكن مرتبطاً بمتغير.',
    en: 'The color will be removed from the product definition on save if it is not linked to a variant.',
  ),
  permissionDenied(
    ar: 'لا تملك صلاحية قراءة ألوان المنتج.',
    en: 'You do not have permission to read product colors.',
  ),

  noColors(ar: 'لا توجد ألوان مضافة.', en: 'No colors have been added.'),
  noReferenceColors(
    ar: 'لا توجد ألوان مرجعية فعالة.',
    en: 'No active reference colors are available.',
  ),
  nameRequired(ar: 'اسم اللون مطلوب.', en: 'Color name is required.'),
  nameDuplicate(
    ar: 'اسم لون المنتج مكرر.',
    en: 'Product color names must be unique.',
  ),
  renameUnavailable(
    ar: 'تعذر العثور على لون المنتج لتغيير اسمه.',
    en: 'The product color could not be found for renaming.',
  ),
  partRequired(ar: 'أضف جزءاً واحداً على الأقل.', en: 'Add at least one part.'),
  partNameRequired(
    ar: 'اسم كل جزء مطلوب عند تعدد الأجزاء.',
    en: 'Name every part when multiple parts exist.',
  ),
  partNameDuplicate(
    ar: 'أسماء الأجزاء يجب أن تكون فريدة.',
    en: 'Part names must be unique.',
  ),
  componentRequired(
    ar: 'أضف مكون لون واحداً على الأقل.',
    en: 'Add at least one color component.',
  ),
  percentageInvalid(
    ar: 'النسبة يجب أن تكون بين 1 و100.',
    en: 'Percentage must be between 1 and 100.',
  ),
  percentageTotalInvalid(
    ar: 'مجموع نسب الجزء يجب أن يساوي 100.',
    en: 'Part percentages must total 100.',
  ),
  componentDuplicate(
    ar: 'لا يمكن تكرار اللون داخل الجزء نفسه.',
    en: 'A color cannot repeat within the same part.',
  ),
  inactiveColor(
    ar: 'لا يمكن ربط لون مرجعي غير فعال جديد.',
    en: 'A new link to an inactive reference color is not allowed.',
  ),
  primaryInvalid(
    ar: 'يمكن تعيين مكوّن أساسي واحد كحد أقصى.',
    en: 'At most one component can be primary.',
  ),
  loadError(
    ar: 'تعذر تحميل الألوان. حاول مجدداً.',
    en: 'Colors could not be loaded. Try again.',
  ),
  save(ar: 'حفظ', en: 'Save'),
  cancel(ar: 'إلغاء', en: 'Cancel'),
  edit(ar: 'تعديل', en: 'Edit'),
  remove(ar: 'إزالة', en: 'Remove'),
  addReferenceColor(ar: 'إضافة لون مرجعي', en: 'Add reference color'),
  composition(ar: 'التركيبة', en: 'Composition'),
  percentageSummary(ar: 'النسب', en: 'Percentages'),
  chooseReference(ar: 'اختر لوناً مرجعياً', en: 'Choose a reference color'),
  partNumber(ar: 'الجزء', en: 'Part'),
  simpleColorHint(
    ar: 'اقترح اسماً من اللون المختار ويمكنك تعديله.',
    en: 'A name is suggested from the selected color and remains editable.',
  ),
  compositeColorHint(
    ar: 'أضف أجزاءً مستقلة، ويجب أن يساوي مجموع كل جزء 100%.',
    en: 'Add independent parts; each part must total 100%.',
  ),
  addColor(ar: 'إضافة لون', en: 'Add color'),
  colorCount(ar: 'عدد الألوان: {count}', en: 'Colors: {count}'),
  duplicateColor(ar: 'تكرار', en: 'Duplicate'),
  copyNameSuffix(ar: 'نسخة', en: 'copy'),
  retry(ar: 'إعادة المحاولة', en: 'Retry');

  const ProductColorsKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.colors.$name';
}
