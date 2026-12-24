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
  quickCreate(ar: 'إنشاء سريع', en: 'Quick create'),
  quickSetupDraftStep(
    ar: 'أدخل البيانات الأساسية والتصنيف لحفظ مسودة تتابع منها إعداد المتغيرات.',
    en: 'Enter the basic information and category to save a draft and continue with variants.',
  ),
  quickSetupCategoryRequired(
    ar: 'اختر تصنيفًا للمنتج قبل إنشاء المسودة.',
    en: 'Choose a category before creating the draft.',
  ),
  resumeQuickSetup(ar: 'متابعة الإنشاء السريع', en: 'Resume quick setup'),
  quickSetupTitle(ar: 'السعر والتكلفة الموحدان', en: 'Uniform price and cost'),
  quickSetupVariantStep(
    ar: 'أضف الألوان والمقاسات وولّد المتغيرات واحفظها قبل المتابعة.',
    en: 'Add colors and sizes, then generate and save the variants to continue.',
  ),
  quickSetupVariants(ar: 'فتح مصفوفة المتغيرات', en: 'Open variant matrix'),
  quickSetupColors(
    ar: 'فتح إعداد الألوان والمقاسات',
    en: 'Open colors and sizes setup',
  ),
  quickSetupScope(
    ar: 'سيُطبَّق السعر والتكلفة على {count} من المتغيرات المحفوظة.',
    en: 'Price and cost apply to all {count} saved variants.',
  ),
  quickSetupUnavailable(
    ar: 'إكمال الإنشاء السريع غير متاح لهذه المسودة الآن.',
    en: 'Quick setup is currently unavailable for this draft.',
  ),
  quickSetupNeedsReview(
    ar: 'تحقّق من حالة الحفظ قبل إعادة الإرسال.',
    en: 'Check the save status before resubmitting.',
  ),
  quickSetupCheckStatus(ar: 'تحقّق من حالة الحفظ', en: 'Check save status'),
  quickSetupComplete(
    ar: 'حُفظ السعر والتكلفة الموحدان. المنتج ما زال مسودة.',
    en: 'Uniform price and cost were saved. The product is still a draft.',
  ),
  quickSetupCost(ar: 'التكلفة الموحدة', en: 'Uniform cost'),
  quickSetupPrice(ar: 'السعر الموحد', en: 'Uniform price'),
  quickSetupInvalidPrice(
    ar: 'أدخل سعرًا أكبر من صفر وضمن دقة العملة.',
    en: 'Enter a price greater than zero within the currency precision.',
  ),
  quickSetupInvalidCost(
    ar: 'أدخل تكلفة تساوي صفرًا أو أكثر وضمن دقة العملة.',
    en: 'Enter a cost of zero or more within the currency precision.',
  ),
  quickSetupCurrency(ar: 'عملة التكلفة {code}', en: 'Cost currency {code}'),
  quickSetupPriceCurrency(ar: 'عملة السعر {code}', en: 'Price currency {code}'),
  quickSetupPriceList(ar: 'قائمة الأسعار', en: 'Price list'),
  quickSetupReason(
    ar: 'التكلفة الأولية عند الإنشاء السريع',
    en: 'Initial cost from quick setup',
  ),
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
