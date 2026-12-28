import 'package:accounting_software/app/core/localization/translations/app_key.dart';

/// Texts of the `nav` section: one entry = key + Arabic + English.
///
/// Add a text by adding one entry; the key is `<prefix>.<name>` (derived),
/// so it cannot be mistyped or duplicated inside the section.
enum NavKeys implements AppKey {
  home(ar: 'الرئيسية', en: 'home'),
  person(ar: 'ملف شخصي', en: 'person'),
  catalog(ar: 'الكتالوج', en: 'Catalog'),
  parties(ar: 'الأطراف', en: 'Parties'),
  purchasing(ar: 'المشتريات', en: 'Purchasing'),
  finance(ar: 'المالية', en: 'Finance'),
  organization(ar: 'الهيكل', en: 'Organization'),
  inventory(ar: 'المخزون', en: 'Inventory'),
  administration(ar: 'الإدارة', en: 'Administration'),
  productsPricing(ar: 'المنتجات والأسعار', en: 'Products and pricing'),
  accounting(ar: 'المحاسبة', en: 'Accounting'),
  settings(ar: 'الإعدادات', en: 'Settings'),
  cashier(ar: 'الكاشير', en: 'Cashier'),
  salesInvoices(ar: 'فواتير البيع والمرتجعات', en: 'Sales and returns'),
  masterData(ar: 'البيانات الأساسية', en: 'Master data'),
  groupProducts(ar: 'تعريف المنتجات', en: 'Product setup'),
  groupPricing(ar: 'الأسعار والتكاليف', en: 'Prices and costs'),
  groupCash(ar: 'النقد والعملات', en: 'Cash and currencies'),
  groupOperations(ar: 'العمليات المالية', en: 'Financial operations'),
  groupPartyBalances(ar: 'أرصدة الأطراف', en: 'Party balances'),
  groupCompany(ar: 'المنشأة', en: 'Company'),
  groupSystem(ar: 'النظام والطباعة', en: 'System and printing');

  const NavKeys({required this.ar, required this.en});

  @override
  final String ar;
  @override
  final String en;

  @override
  String get key => 'nav.$name';
}
