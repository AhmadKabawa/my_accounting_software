import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductLookupKeys implements AppKey {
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
  loadFailed(ar: 'تعذر تحميل البيانات', en: 'Could not load data'),
  retry(ar: 'إعادة المحاولة', en: 'Retry');

  const ProductLookupKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.productLookup.$name';
}
