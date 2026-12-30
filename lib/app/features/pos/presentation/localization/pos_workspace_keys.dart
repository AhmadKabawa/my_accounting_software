import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum PosWorkspaceKeys implements AppKey {
  workspace('مساحة البيع', 'Sales workspace'),
  currentInvoice('الفاتورة الحالية', 'Current invoice'),
  amountDue('المبلغ المستحق', 'Amount due'),
  subtotal('المجموع بعد خصومات البنود', 'Subtotal after line discounts'),
  lineDiscounts('خصومات البنود', 'Line discounts'),
  invoiceDiscount('خصم الفاتورة', 'Invoice discount'),
  catalog('دليل المنتجات', 'Product catalog'),
  categories('التصنيفات', 'Categories'),
  findCategory('بحث في التصنيفات', 'Find a category'),
  noCategories('لا توجد تصنيفات مطابقة', 'No matching categories'),
  pinned('المثبّتة', 'Pinned'),
  shiftActions('عمليات الوردية', 'Shift actions'),
  shiftOpen('وردية مفتوحة', 'Shift open'),
  disconnected('غير متصل', 'Offline'),
  heldCount('المعلّقة · {count}', 'Held · {count}'),
  newInvoice('فاتورة جديدة', 'New invoice'),
  invoiceTotal(
    'الفاتورة · {count} · ≈ {total}',
    'Invoice · {count} · ≈ {total}',
  ),
  allProducts('كل الأصناف', 'All products'),
  cards('بطاقات', 'Cards'),
  strips('شرائح', 'List'),
  hideCategories('طي التصنيفات', 'Collapse categories'),
  sortName('بالاسم', 'By name'),
  shown('المعروض {count}', '{count} shown');

  const PosWorkspaceKeys(this.ar, this.en);

  @override
  final String ar;

  @override
  final String en;

  @override
  String get key => 'posWorkspace.$name';
}
