import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductWizardKeys implements AppKey {
  pageTitle(ar: 'إنشاء منتج', en: 'Create product'),
  pageDescription(
    ar: 'أدخل بيانات المنتج الأساسية ثم التصنيفات والأجناس.',
    en: 'Enter the product identity, then its categories and genders.',
  ),
  basicStep(ar: 'البيانات الأساسية', en: 'Basic information'),
  catalogStep(ar: 'التصنيفات والأجناس', en: 'Categories and genders'),
  name(ar: 'اسم المنتج', en: 'Product name'),
  modelCode(ar: 'رمز الموديل', en: 'Model code'),
  generateModelCode(ar: 'توليد الرمز', en: 'Generate code'),
  productType(ar: 'نوع المنتج', en: 'Product type'),
  brand(ar: 'الماركة', en: 'Brand'),
  originCountry(ar: 'بلد المنشأ', en: 'Country of origin'),
  description(ar: 'الوصف', en: 'Description'),
  authenticity(ar: 'حالة الأصالة', en: 'Authenticity'),
  original(ar: 'أصلي', en: 'Original'),
  nonOriginal(ar: 'غير أصلي', en: 'Non-original'),
  unknown(ar: 'غير محدد', en: 'Unknown'),
  categories(ar: 'التصنيفات', en: 'Categories'),
  primaryCategory(ar: 'التصنيف الأساسي', en: 'Primary category'),
  genders(ar: 'الأجناس', en: 'Genders'),
  sizingHint(
    ar: 'يساعد نوع المنتج والجنس في اقتراح مجموعات المقاسات.',
    en: 'Product type and gender help suggest size groups.',
  ),
  next(ar: 'التالي', en: 'Next'),
  back(ar: 'السابق', en: 'Back'),
  create(ar: 'إنشاء المسودة', en: 'Create draft'),
  permissionTitle(
    ar: 'لا تملك صلاحية إنشاء المنتجات',
    en: 'You cannot create products',
  ),
  permissionDescription(
    ar: 'تتطلب هذه العملية صلاحية إدارة الكتالوج.',
    en: 'This action requires catalog management permission.',
  ),
  validationRequired(
    ar: 'أدخل اسم المنتج واختر نوع المنتج للمتابعة.',
    en: 'Enter a product name and select a product type to continue.',
  ),
  addNew(ar: 'إضافة جديد', en: 'Add new'),
  lockedType(
    ar: 'لا يمكن تغيير النوع بعد ربط متغيرات أو قيم خصائص بالمنتج.',
    en: 'The type cannot change after variants or attribute values are linked.',
  ),
  slugConflict(
    ar: 'تعذر إنشاء رمز رابط فريد بعد عدة محاولات. حاول مرة أخرى.',
    en: 'Could not generate a unique product slug after several attempts. Try again.',
  ),
  creating(ar: 'جارٍ إنشاء المسودة…', en: 'Creating draft…'),
  lookupCodeFilter(ar: 'توفر الرمز', en: 'Code availability'),
  lookupHasCode(ar: 'له رمز', en: 'With code'),
  lookupWithoutCode(ar: 'بلا رمز', en: 'Without code'),
  lookupSortName(ar: 'الاسم', en: 'Name'),
  lookupSortCode(ar: 'الرمز', en: 'Code'),
  categoryHierarchyFilter(ar: 'مستوى التصنيف', en: 'Category level'),
  categoryTopLevel(ar: 'تصنيف رئيسي', en: 'Top-level category'),
  categorySubcategory(ar: 'تصنيف فرعي', en: 'Subcategory'),
  categorySortName(ar: 'الاسم', en: 'Name'),
  categorySortPath(ar: 'المسار', en: 'Path'),
  lookupLoadFailed(ar: 'تعذر تحميل البيانات', en: 'Could not load data'),
  lookupRetry(ar: 'إعادة المحاولة', en: 'Retry');

  const ProductWizardKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.wizard.${toString().split('.').last}';
}
