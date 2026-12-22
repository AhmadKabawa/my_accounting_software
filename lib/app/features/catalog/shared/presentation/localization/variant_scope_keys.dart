import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum VariantScopeKeys implements AppKey {
  label(ar: 'نطاق التطبيق', en: 'Scope'),
  whole(ar: 'كل المنتج', en: 'Whole product'),
  colors(ar: 'لون', en: 'Color'),
  sizes(ar: 'مقاس', en: 'Size'),
  intersection(ar: 'لون × مقاس', en: 'Color × size'),
  variants(ar: 'متغيرات', en: 'Variants'),
  impact(
    ar: 'سيتأثر {count} من {total} متغيراً',
    en: '{count} of {total} variants affected',
  ),
  details(ar: 'عرض المحدد', en: 'Show selection'),
  hideDetails(ar: 'إخفاء المحدد', en: 'Hide selection'),
  noTargets(ar: 'لا توجد متغيرات مطابقة', en: 'No matching variants');

  const VariantScopeKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'catalog.variantScope.$name';
}
