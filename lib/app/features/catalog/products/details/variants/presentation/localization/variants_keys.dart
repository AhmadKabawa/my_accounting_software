import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductVariantsKeys implements AppKey {
  staleColorReference(
    ar: 'اللون المرتبط بهذا المتغير لم يعد ضمن ألوان المنتج. أصلح المتغير أو احذفه صراحة.',
    en: 'This variant references a color no longer selected for the product. Repair or explicitly remove the variant.',
  ),
  staleSizeReference(
    ar: 'المقاس المرتبط بهذا المتغير لم يعد ضمن مقاسات المنتج. أصلح المتغير أو احذفه صراحة.',
    en: 'This variant references a size no longer selected for the product. Repair or explicitly remove the variant.',
  ),
  variantsTitle(ar: 'متغيرات المنتج', en: 'Product variants'),
  editVariant(ar: 'تعديل المتغير', en: 'Edit variant'),
  doneEditing(ar: 'إغلاق', en: 'Close'),
  closeEditor(ar: 'إغلاق المحرر', en: 'Close editor'),
  unsavedEditsTitle(ar: 'تعديلات غير مطبقة', en: 'Unapplied changes'),
  unsavedEditsMessage(
    ar: 'توجد تعديلات لم تُرسل عبر الحفظ العام. هل تريد تجاهلها؟',
    en: 'There are changes not yet submitted by the main Save action. Discard them?',
  ),
  discardEdits(ar: 'تجاهل التعديلات', en: 'Discard changes'),
  keepEditing(ar: 'متابعة التحرير', en: 'Keep editing'),
  variantNotFound(
    ar: 'لم يعد هذا المتغير متاحاً.',
    en: 'This variant is no longer available.',
  ),
  variantsDescription(
    ar: 'أنشئ المتغيرات صراحةً من ألوان المنتج ومقاساته المحددة.',
    en: 'Add variants explicitly from the selected product colors and sizes.',
  ),
  skuPreview(ar: 'معاينة SKU', en: 'SKU preview'),
  manualSku(ar: 'SKU', en: 'SKU'),
  modelCode(ar: 'رمز النموذج', en: 'Model code'),
  colorCode(ar: 'رمز اللون', en: 'Color code'),
  sizeCode(ar: 'رمز المقاس', en: 'Size code'),
  advanced(ar: 'متقدم', en: 'Advanced'),
  addVariant(ar: 'إضافة متغير', en: 'Add variant'),

  notSelected(ar: 'غير محدد', en: 'Not selected'),
  chooseColor(ar: 'لون المنتج', en: 'Product color'),
  editColorInMatrix(
    ar: 'لتغيير اللون، عطّل هذه الخلية وفعّل الخلية المطلوبة في المصفوفة.',
    en: 'To change color, disable this cell and enable the target cell in the matrix.',
  ),
  chooseSize(ar: 'اختر المقاس', en: 'Choose size'),
  chooseUnit(ar: 'اختر وحدة البيع', en: 'Choose selling unit'),
  attributesSection(ar: 'خصائص المتغير', en: 'Variant attributes'),
  unitSection(ar: 'وحدة هذا المتغير', en: 'Unit assigned to this variant'),
  rowUnitDescription(
    ar: 'هذه الوحدة تخص هذا المتغير وحده. إضافة وحدة في إدارة الوحدات تجعلها خياراً متاحاً فقط ولا تعيّنها تلقائياً؛ كما أن تغيير وحدة المتغيرات الجديدة لا يغيّر المتغيرات الموجودة.',
    en: 'This unit belongs to this variant only. Adding a unit in Unit Management only makes it available as an option; it does not assign it automatically. Changing the new-variant unit does not affect existing variants.',
  ),
  unresolvedUnitId(
    ar: 'معرّف الوحدة المحفوظ: {id} (تعذر تحميل اسم الوحدة).',
    en: 'Saved unit ID: {id} (the unit name could not be loaded).',
  ),
  unresolvedColorId(
    ar: 'معرّف اللون المحفوظ: {id} (تعذر تحميل اسم اللون).',
    en: 'Saved color ID: {id} (the color name could not be loaded).',
  ),
  unresolvedColorReference(
    ar: 'مرجع اللون المؤقت: {id} (تعذر تحميل اسم اللون).',
    en: 'Temporary color reference: {id} (the color name could not be loaded).',
  ),
  unresolvedSizeId(
    ar: 'معرّف المقاس المحفوظ: {id} (تعذر تحميل اسم المقاس).',
    en: 'Saved size ID: {id} (the size name could not be loaded).',
  ),
  newVariantsUnit(ar: 'وحدة المتغيرات الجديدة', en: 'Unit for new variants'),
  newVariantsUnitDescription(
    ar: 'الوحدات التي تضيفها في إدارة الوحدات تظهر هنا كخيارات فقط. اختيار وحدة هنا يطبقها على المتغيرات التي تنشئها لاحقاً؛ ويمكن تعيين وحدة مختلفة لكل متغير من بطاقته.',
    en: 'Units added in Unit Management appear here as options only. The selection applies to variants you create next; each variant can have a different unit assigned in its card.',
  ),
  identifiersSection(ar: 'الاسم ورمز التعريف', en: 'Name and identifier'),
  savedVariant(ar: 'محفوظ', en: 'Saved'),
  draftVariant(ar: 'مسودة', en: 'Draft'),
  matrixReadOnly(
    ar: 'إنشاء المتغيرات متاح للمستخدمين المخولين بإدارة المتغيرات فقط.',
    en: 'Variant generation is available only to users allowed to manage variants.',
  ),
  generateVariantsTitle(ar: 'توليد المتغيرات', en: 'Generate variants'),
  generateVariantsDescription(
    ar: 'اختر الألوان والمقاسات المطلوبة لمعاينة التركيبات قبل إضافتها.',
    en: 'Select the colors and sizes to preview combinations before adding them.',
  ),
  reviewAndGenerateMissing(
    ar: 'مراجعة التركيبات الناقصة وتوليدها',
    en: 'Review and generate missing combinations',
  ),
  dismissMissingCombinations(ar: 'لاحقاً', en: 'Later'),
  missingCombinationCount(
    ar: 'التركيبات الناقصة أو الموقوفة: {count}',
    en: 'Missing or inactive combinations: {count}',
  ),
  generateVariants(ar: 'توليد المتغيرات', en: 'Generate variants'),
  inheritValues(ar: 'وراثة السعر والتكلفة', en: 'Inherit price and cost'),
  inheritPrice(ar: 'مرجع السعر', en: 'Price reference'),
  inheritCost(ar: 'مرجع التكلفة', en: 'Cost reference'),
  inheritUniformPrice(
    ar: 'يرث السعر {amount} من الموديل',
    en: 'Inherits the model price of {amount}',
  ),
  inheritUniformCost(
    ar: 'يرث التكلفة {amount} من الموديل',
    en: 'Inherits the model cost of {amount}',
  ),
  inheritReferenceFor(
    ar: '{measure} لـ {target}',
    en: '{measure} for {target}',
  ),
  inheritMissing(
    ar: 'لا توجد قيمة مرجعية مؤكدة. يبقى الحقل ناقصًا.',
    en: 'There is no confirmed reference value. The field stays empty.',
  ),
  inheritUnavailable(
    ar: 'تعذر تحميل القيم المرجعية. يمكنك توليد المتغيرات دون وراثة.',
    en: 'Reference values could not load. You can generate variants without inheritance.',
  ),
  inheritSkip(ar: 'اترك القيمة فارغة', en: 'Leave value empty'),
  inheritReason(
    ar: 'وراثة قيمة الموديل لمتغير جديد',
    en: 'Model value inherited by a new variant',
  ),
  inheritPending(
    ar: 'ستُحفظ القيم المرجعية مع المتغيرات الجديدة عند حفظ المنتج.',
    en: 'Reference values will be saved with the new variants when you save the product.',
  ),
  inheritDiscard(
    ar: 'إزالة الوراثة من المسودة',
    en: 'Remove inheritance from draft',
  ),
  cancelGeneration(ar: 'إلغاء', en: 'Cancel'),
  selectedColors(ar: 'الألوان المحددة', en: 'Selected colors'),
  selectedSizes(ar: 'المقاسات المحددة', en: 'Selected sizes'),
  generationCount(ar: 'عدد التركيبات', en: 'Combinations'),
  generationLimitReached(
    ar: 'يمكن توليد 200 تركيبة كحد أقصى في العملية الواحدة. قلّل الاختيارات ثم حاول مجدداً.',
    en: 'A maximum of 200 combinations can be generated at once. Reduce your selections and try again.',
  ),
  noSelectedCombinations(
    ar: 'اختر لوناً أو مقاساً واحداً على الأقل.',
    en: 'Select at least one color or size.',
  ),
  alreadyExists(ar: 'موجود بالفعل', en: 'Already exists'),
  reactivateExisting(ar: 'سيُعاد تفعيله', en: 'Will be reactivated'),
  newVariant(ar: 'جديد', en: 'New'),
  matrixDescription(
    ar: 'فعّل التركيبات المطلوبة من تقاطع ألوان المنتج ومقاساته. التركيبات المحفوظة مقفلة.',
    en: 'Enable the required combinations where product colors and sizes intersect. Saved combinations are locked.',
  ),
  matrixView(ar: 'عرض المصفوفة', en: 'Matrix view'),
  listView(ar: 'عرض القائمة', en: 'List view'),
  noColor(ar: 'بدون لون', en: 'No color'),
  noSize(ar: 'بدون مقاس', en: 'No size'),
  noUnits(ar: 'لا توجد وحدات متاحة.', en: 'No units are available.'),
  variantName(ar: 'اسم المتغير', en: 'Variant name'),
  productColorName(ar: 'اسم لون المنتج', en: 'Product color name'),
  renameColorConfirmTitle(
    ar: 'تأكيد تغيير اسم اللون',
    en: 'Confirm color rename',
  ),
  renameColorConfirmMessage(
    ar: 'سيؤثر تغيير اسم اللون على العرض والطباعة لـ {count} متغير في هذا المنتج. لا يتغير SKU ولا الباركود ولا الأسعار.',
    en: 'Renaming this color affects display and print for {count} variants in this product. SKU, barcodes and prices will not change.',
  ),
  bulkRenameColor(ar: 'تغيير اسم اللون للمحدد', en: 'Rename selected color'),
  bulkRenameColorMixed(
    ar: 'حدّد متغيرات بلون واحد فقط لتغيير اسم اللون.',
    en: 'Select variants with one shared color to rename the color.',
  ),
  renameColorConfirmAction(ar: 'تأكيد تغيير الاسم', en: 'Confirm rename'),
  savedColorRenameNote(
    ar: 'تغيير الاسم يؤثر على العرض والطباعة فقط، ولا يغيّر SKU أو الباركود أو الأسعار.',
    en: 'Renaming affects display and print only; SKU, barcodes and prices stay unchanged.',
  ),
  generatedSku(ar: 'مولّد تلقائياً', en: 'Generated'),
  savedSku(ar: 'SKU محفوظ', en: 'Saved SKU'),
  skuStatus(ar: 'حالة SKU', en: 'SKU status'),
  manualOverride(ar: 'تعديل يدوي', en: 'Manual override'),
  defaultVariant(ar: 'المتغير الافتراضي', en: 'Default variant'),
  activeVariant(ar: 'نشط', en: 'Active'),
  inactiveVariant(ar: 'متوقف', en: 'Inactive'),
  removeVariant(ar: 'إيقاف المتغير', en: 'Deactivate variant'),
  activateVariant(ar: 'تفعيل المتغير', en: 'Activate variant'),
  protectedVariant(
    ar: 'لون ومقاس المتغير المحفوظ ثابتان. يمكن إكمال الاسم أو وحدة البيع إذا كانا فارغين؛ وتغيير SKU يحتاج تأكيداً صريحاً.',
    en: 'The saved variant color and size are fixed. A missing name or selling unit can be filled; changing its SKU requires explicit confirmation.',
  ),
  confirmSavedSkuEdit(
    ar: 'تأكيد تعديل SKU المحفوظ',
    en: 'Confirm saved SKU change',
  ),
  confirmSavedSkuMessage(
    ar: 'سيتم تغيير SKU لمتغير محفوظ. سيُرسل التغيير عبر B-57، ويرفض الخادم أي قيمة مستخدمة مسبقاً.',
    en: 'You are changing the SKU of a saved variant. B-57 will apply the change, and the server will reject any SKU already in use.',
  ),
  confirmSavedSkuImpact(
    ar: 'قد تتأثر الملصقات أو الأنظمة الخارجية التي تعتمد على SKU الحالي.',
    en: 'Labels or external systems that rely on the current SKU may be affected.',
  ),
  confirmSavedSkuAction(ar: 'السماح بتعديل SKU', en: 'Allow SKU change'),

  noVariants(
    ar: 'لم تتم إضافة متغيرات بعد.',
    en: 'No variants have been added yet.',
  ),
  noColors(
    ar: 'لا توجد ألوان منتج محددة.',
    en: 'No product colors are selected.',
  ),
  noSizes(ar: 'لا توجد مقاسات محددة.', en: 'No sizes are selected.'),
  loadFailed(ar: 'تعذر تحميل المتغيرات.', en: 'Could not load variants.'),
  retry(ar: 'إعادة المحاولة', en: 'Retry'),
  duplicateSku(
    ar: 'رمز SKU مكرر بين المتغيرات النشطة.',
    en: 'SKU is duplicated among active variants.',
  ),
  skuPreflightFailed(
    ar: 'تعذر التحقق من تفرد رموز SKU حالياً. أعد المحاولة قبل توليد المتغيرات.',
    en: 'Could not verify SKU uniqueness. Retry the check before generating variants.',
  ),
  requiredOptionValuesUnsupported(
    ar: 'نوع المنتج يتطلب قيماً لخصائص المتغيرات، وتوليدها غير مدعوم في هذا القسم حالياً. أكمل خصائص المتغيرات أولاً.',
    en: 'This product type requires variant option values, which this section cannot create yet. Complete variant options before generating variants.',
  ),
  duplicateCombination(
    ar: 'تركيبة اللون والمقاس موجودة بالفعل، بما في ذلك المتغيرات المتوقفة.',
    en: 'This color/size combination already exists, including inactive variants.',
  ),
  invalidSku(
    ar: 'يجب أن يتكون SKU من أحرف لاتينية كبيرة وأرقام وشرطة أو نجمة، وبحد أقصى 100 حرف.',
    en: 'SKU must contain uppercase ASCII letters, digits, hyphens or asterisks, up to 100 characters.',
  ),
  unitRequired(
    ar: 'يجب تحديد وحدة لهذا المتغير حسب نوع المنتج.',
    en: 'A unit is required for this variant based on the product type.',
  ),
  unavailable(
    ar: 'احفظ المنتج أولاً لإدارة المتغيرات.',
    en: 'Save the product first to manage variants.',
  );

  const ProductVariantsKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.variants.$name';
}
