import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum CurrenciesKeys implements AppKey {
  title(ar: 'العملات', en: 'Currencies'),
  breadcrumb(ar: 'العملات', en: 'Currencies'),
  search(ar: 'ابحث بالرمز أو الاسم', en: 'Search by code or name'),
  add(ar: 'عملة جديدة', en: 'New currency'),
  addTitle(ar: 'إضافة عملة', en: 'Add currency'),
  edit(ar: 'تعديل العملة', en: 'Edit currency'),
  save(ar: 'حفظ', en: 'Save'),
  cancel(ar: 'إلغاء', en: 'Cancel'),
  code(ar: 'الرمز', en: 'Code'),
  codeUppercase(
    ar: 'استخدم أحرفاً كبيرة في الرمز',
    en: 'Use uppercase letters in the code',
  ),
  name(ar: 'الاسم', en: 'Name'),
  symbol(ar: 'رمز العرض', en: 'Display symbol'),
  country(ar: 'بلد الإصدار', en: 'Issuing country'),
  chooseCountry(ar: 'اختر بلد الإصدار', en: 'Choose issuing country'),
  addCountry(ar: 'إضافة دولة', en: 'Add country'),
  decimalPlaces(ar: 'المنازل العشرية', en: 'Decimal places'),
  roundingIncrement(ar: 'خطوة التقريب', en: 'Rounding increment'),
  roundingIncrementHelp(
    ar: 'الصفر يعني عدم تطبيق خطوة تقريب. إذا كانت أكبر من صفر، يُقرّب المبلغ إلى مضاعفات هذه القيمة ثم إلى عدد المنازل المحدد.',
    en: 'Zero disables increment rounding. A positive value rounds to its multiples, then to the configured decimal places.',
  ),
  roundingMethod(ar: 'طريقة التقريب', en: 'Rounding method'),
  halfUp(ar: 'الأقرب (HALF_UP)', en: 'Nearest (HALF_UP)'),
  up(ar: 'بعيداً عن الصفر (UP)', en: 'Away from zero (UP)'),
  down(ar: 'نحو الصفر (DOWN)', en: 'Toward zero (DOWN)'),
  preview(ar: 'معاينة التقريب', en: 'Rounding preview'),
  roundingPreviewResult(
    ar: 'المبلغ {original} بعد التقريب: {rounded} {symbol}',
    en: 'Amount {original} rounded: {rounded} {symbol}',
  ),
  previewAmount(
    ar: 'المبلغ التجريبي 123.456789',
    en: 'Sample amount 123.456789',
  ),
  base(ar: 'عملة أساسية', en: 'Base currency'),
  active(ar: 'فعّالة', en: 'Active'),
  inactive(ar: 'متوقفة', en: 'Inactive'),
  status(ar: 'الحالة', en: 'Status'),
  allStatuses(ar: 'كل الحالات', en: 'All statuses'),
  filterCountry(ar: 'بلد الإصدار', en: 'Issuing country'),
  allCountries(ar: 'كل البلدان', en: 'All countries'),
  activate(ar: 'تفعيل', en: 'Activate'),
  deactivate(ar: 'إيقاف', en: 'Deactivate'),
  deactivateTitle(ar: 'إيقاف العملة', en: 'Deactivate currency'),
  deactivateMessage(
    ar: 'هل تريد إيقاف العملة {name}؟',
    en: 'Deactivate currency {name}?',
  ),
  sortCode(ar: 'الرمز', en: 'Code'),
  sortName(ar: 'الاسم', en: 'Name'),
  sortCreated(ar: 'تاريخ الإضافة', en: 'Created date'),
  empty(ar: 'لا توجد عملات', en: 'No currencies'),
  emptyDescription(
    ar: 'أضف العملات التي يستخدمها متجرك.',
    en: 'Add the currencies used by your store.',
  ),
  noResults(ar: 'لا توجد نتائج', en: 'No results'),
  noResultsDescription(
    ar: 'جرّب تغيير البحث أو الفلاتر.',
    en: 'Try changing the search or filters.',
  ),
  saved(ar: 'تم حفظ العملة', en: 'Currency saved'),
  statusUpdated(ar: 'تم تحديث حالة العملة', en: 'Currency status updated'),
  required(ar: 'هذا الحقل مطلوب', en: 'This field is required'),
  codeTooLong(
    ar: 'يجب ألا يتجاوز الرمز 10 أحرف',
    en: 'Code must be 10 characters or fewer',
  ),
  nameTooLong(
    ar: 'يجب ألا يتجاوز الاسم 100 حرف',
    en: 'Name must be 100 characters or fewer',
  ),
  symbolTooLong(
    ar: 'يجب ألا يتجاوز رمز العرض 10 أحرف',
    en: 'Display symbol must be 10 characters or fewer',
  ),
  decimalPlacesRange(
    ar: 'عدد المنازل يجب أن يكون بين 0 و8',
    en: 'Decimal places must be between 0 and 8',
  ),
  incrementInvalid(
    ar: 'أدخل قيمة عشرية غير سالبة وبحد أقصى 6 منازل',
    en: 'Enter a non-negative decimal with at most 6 places',
  ),
  duplicateCode(
    ar: 'رمز العملة مستخدم مسبقاً',
    en: 'Currency code already exists',
  ),
  invalidCountry(
    ar: 'بلد الإصدار غير موجود أو لم يعد صالحاً',
    en: 'The issuing country does not exist or is no longer valid',
  ),
  activePriceListUse(
    ar: 'لا يمكن إيقاف العملة لأنها مستخدمة في قائمة أسعار فعّالة',
    en: 'An active price list uses this currency',
  ),
  baseCannotDeactivate(
    ar: 'لا يمكن إيقاف العملة الأساسية',
    en: 'The base currency cannot be deactivated',
  ),
  noDelete(
    ar: 'لا يمكن حذف العملات؛ أوقف العملة بدلاً من ذلك',
    en: 'Currencies cannot be deleted; deactivate instead',
  ),
  roundingPreviewUnavailable(
    ar: 'تعذرت معاينة التقريب بهذه الإعدادات',
    en: 'Rounding preview unavailable',
  ),
  countryLoadError(ar: 'تعذر تحميل البلدان', en: 'Could not load countries'),
  countryUnknown(ar: 'بلد غير معروف', en: 'Unknown country');

  const CurrenciesKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'finance.currencies.${toString().split('.').last}';
}
