import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductTaskKeys implements AppKey {
  quickActions(ar: 'إجراءات سريعة', en: 'Quick actions'),
  unavailable(ar: 'المهمة غير متاحة', en: 'Task unavailable'),
  identity(ar: 'هوية الموديل', en: 'Model identity'),
  dimensions(
    ar: '{colors} ألوان × {sizes} مقاسات · {active} فعال · {inactive} موقوف',
    en: '{colors} colors × {sizes} sizes · {active} active · {inactive} inactive',
  ),
  readOnly(ar: 'قراءة فقط', en: 'Read only'),
  accountingCost(ar: 'التكلفة المحاسبية', en: 'Accounting cost'),
  price(ar: 'السعر', en: 'Price'),
  quantity(ar: 'الكمية', en: 'Quantity'),
  status(ar: 'الحالة', en: 'Status'),
  barcode(ar: 'الباركود', en: 'Barcode'),
  unit(ar: 'الوحدة', en: 'Unit'),
  print(ar: 'طباعة', en: 'Print');

  const ProductTaskKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'catalog.productTask.$name';
}
