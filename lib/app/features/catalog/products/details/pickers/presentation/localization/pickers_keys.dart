import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum PickersKeys implements AppKey {
  search(ar: 'بحث', en: 'Search'),
  noOptions(ar: 'لا توجد خيارات', en: 'No options'),
  noResults(ar: 'لا توجد نتائج مطابقة', en: 'No matching results'),
  loading(ar: 'جارٍ تحميل الخيارات', en: 'Loading options'),
  loadFailed(ar: 'تعذر تحميل الخيارات', en: 'Could not load options'),
  retry(ar: 'إعادة المحاولة', en: 'Retry'),
  addNew(ar: 'إضافة جديد', en: 'Add new'),
  parentCategory(ar: 'التصنيف الأب', en: 'Parent category'),
  allCategories(ar: 'كل التصنيفات', en: 'All categories'),
  primaryCategory(ar: 'التصنيف الأساسي', en: 'Primary category'),
  activeOnly(ar: 'النشطة فقط', en: 'Active only');

  const PickersKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.pickers.$name';
}
