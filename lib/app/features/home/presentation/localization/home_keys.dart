import 'package:accounting_software/app/core/localization/translations/app_key.dart';

/// User-facing copy owned by the dashboard feature.
enum HomeKeys implements AppKey {
  dashboardTitle(ar: 'لوحة التحكم', en: 'Dashboard'),
  noAvailableCardsTitle(
    ar: 'لا توجد وجهات متاحة حالياً',
    en: 'No destinations are available yet',
  ),
  noAvailableCardsDescription(
    ar: 'ستظهر هنا الشاشات المتاحة لك عند تفعيلها.',
    en: 'Available screens will appear here when they are enabled.',
  ),
  financialAccountsTitle(ar: 'الحسابات المالية', en: 'Financial accounts'),
  cashboxesTitle(ar: 'الصناديق وعملاتها', en: 'Cashboxes and currencies'),
  banksTitle(ar: 'البنوك والحسابات البنكية', en: 'Banks and bank accounts'),
  suppliersTitle(ar: 'الموردون', en: 'Suppliers'),
  customersTitle(ar: 'الزبائن', en: 'Customers'),
  organizationTitle(ar: 'الفروع والمستودعات', en: 'Branches & warehouses'),
  organizationDescription(ar: 'إدارة الفروع ومستودعات المتجر.', en: 'Manage store branches and warehouses.'),
  systemSettingsTitle(ar: 'إعدادات النظام', en: 'System settings'),
  systemSettingsDescription(ar: 'قراءة مفاتيح النظام ونطاقاتها.',
      en: 'Read system settings and their scope.');

  const HomeKeys({required this.ar, required this.en});

  @override
  final String ar;

  @override
  final String en;

  @override
  String get key => 'home.$name';
}
