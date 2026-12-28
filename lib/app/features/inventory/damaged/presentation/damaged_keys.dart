import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum DamagedKeys implements AppKey {
  title('المخزون التالف', 'Damaged stock'),
  search('ابحث بالمنتج أو رمز SKU', 'Search by product or SKU'),
  all('أرصدة التالف', 'Damaged stock rows'),
  matching('الأرصدة المطابقة', 'Matching stock rows'),
  branch('الفرع', 'Branch'),
  sku('رمز SKU', 'SKU'),
  color('اللون', 'Color'),
  size('المقاس', 'Size'),
  dispose('إتلاف', 'Write off'),
  returnSupplier('إرجاع للمورد', 'Return to supplier'),
  resell('إعادة للبيع', 'Return to sellable stock'),
  blocked(
    'لا تتوفر صلاحية التشغيل أو شروط هذا الإجراء.',
    'Operating access or action prerequisites are missing.',
  ),
  empty('لا يوجد مخزون تالف متاح', 'No available damaged stock'),
  emptyDescription(
    'تظهر هنا الأصناف المتاحة في مستودعات التالف المصرح بها.',
    'Available items in authorized damaged warehouses appear here.',
  ),
  noResults('لا يوجد مخزون تالف مطابق', 'No matching damaged stock'),
  clearFilters('غيّر البحث أو الفلاتر.', 'Adjust your search or filters.'),
  unavailable('—', '—');

  const DamagedKeys(this.ar, this.en);
  @override
  final String ar, en;
  @override
  String get key => 'damagedStock.$name';
}
