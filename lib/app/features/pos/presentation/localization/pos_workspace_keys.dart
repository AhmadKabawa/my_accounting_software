import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum PosWorkspaceKeys implements AppKey {
  workspace('مساحة البيع', 'Sales workspace'),
  currentInvoice('الفاتورة الحالية', 'Current invoice'),
  catalog('دليل المنتجات', 'Product catalog'),
  categories('التصنيفات', 'Categories'),
  findCategory('بحث في التصنيفات', 'Find a category'),
  noCategories('لا توجد تصنيفات مطابقة', 'No matching categories'),
  pinned('المثبّتة', 'Pinned'),
  shown('المعروض {count}', '{count} shown'),
  lines('{count} سطر', '{count} lines');

  const PosWorkspaceKeys(this.ar, this.en);

  @override
  final String ar;

  @override
  final String en;

  @override
  String get key => 'posWorkspace.$name';
}
