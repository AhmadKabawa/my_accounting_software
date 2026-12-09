import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductVariantsKeys implements AppKey {
  variantsTitle(ar: 'متغيرات المنتج', en: 'Product variants'),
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
  editVariant(ar: 'تعديل المتغير', en: 'Edit variant'),
  notSelected(ar: 'غير محدد', en: 'Not selected'),
  chooseColor(ar: 'اختر لون المنتج', en: 'Choose product color'),
  chooseSize(ar: 'اختر المقاس', en: 'Choose size'),
  chooseUnit(ar: 'اختر وحدة البيع', en: 'Choose selling unit'),
  matrixDescription(ar: 'فعّل التركيبات المطلوبة من تقاطع ألوان المنتج ومقاساته. التركيبات المحفوظة مقفلة.', en: 'Enable the required combinations where product colors and sizes intersect. Saved combinations are locked.'),
  noColor(ar: 'بدون لون', en: 'No color'),
  noSize(ar: 'بدون مقاس', en: 'No size'),
  noUnits(ar: 'لا توجد وحدات متاحة.', en: 'No units are available.'),
  variantName(ar: 'اسم المتغير', en: 'Variant name'),
  generatedSku(ar: 'مولّد تلقائياً', en: 'Generated'),
  manualOverride(ar: 'تعديل يدوي', en: 'Manual override'),
  defaultVariant(ar: 'المتغير الافتراضي', en: 'Default variant'),
  activeVariant(ar: 'نشط', en: 'Active'),
  inactiveVariant(ar: 'متوقف', en: 'Inactive'),
  removeVariant(ar: 'إزالة المتغير', en: 'Remove variant'),
  protectedVariant(
    ar: 'هذا المتغير محفوظ حالياً دون مصدر موثوق للتحقق من استخدامه.',
    en: 'This saved variant is locked until its usage can be checked safely.',
  ),
  noVariants(ar: 'لم تتم إضافة متغيرات بعد.', en: 'No variants have been added yet.'),
  noColors(ar: 'لا توجد ألوان منتج محددة.', en: 'No product colors are selected.'),
  noSizes(ar: 'لا توجد مقاسات محددة.', en: 'No sizes are selected.'),
  loadFailed(ar: 'تعذر تحميل المتغيرات.', en: 'Could not load variants.'),
  retry(ar: 'إعادة المحاولة', en: 'Retry'),
  duplicateSku(ar: 'رمز SKU مكرر بين المتغيرات النشطة.', en: 'SKU is duplicated among active variants.'),
  unavailable(ar: 'احفظ المنتج أولاً لإدارة المتغيرات.', en: 'Save the product first to manage variants.');

  const ProductVariantsKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.variants.$name';
}
