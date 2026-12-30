import 'package:accounting_software/app/core/localization/translations/app_key.dart';

/// User-facing copy owned by the dashboard feature.
enum HomeKeys implements AppKey {
  dashboardTitle(ar: 'لوحة التحكم', en: 'Dashboard'),
  chooseBranch(ar: 'اختر فرعاً', en: 'Select a branch'),
  branchHint(
    ar: 'اختر الفرع من شريط التطبيق لعرض نشاطه.',
    en: 'Select a branch in the app bar to see its activity.',
  ),
  accessError(ar: 'تعذّر تحميل الصلاحيات', en: 'Could not load access'),
  refresh(ar: 'تحديث اللوحة', en: 'Refresh dashboard'),
  asOf(ar: 'وقت القراءة {time}', en: 'As of {time}'),
  unavailable(ar: 'تعذّر التحميل', en: 'Unavailable'),
  today(ar: 'اليوم', en: 'Today'),
  sales(ar: 'فواتير المبيعات', en: 'Sales invoices'),
  week(ar: 'آخر ٧ أيام', en: 'Last 7 days'),
  activity(ar: 'نشاط الفرع', en: 'Branch activity'),
  invoiceCount(ar: 'عدد الفواتير', en: 'Invoice count'),
  totals(ar: 'إجمالي المبيعات', en: 'Sales total'),
  dailyTrend(ar: 'عدد الفواتير يومياً', en: 'Invoices by day'),
  weeklyTrend(ar: 'عدد الفواتير حسب الفترة', en: 'Invoices by date range'),
  contextWeek(
    ar: 'عدد الفواتير في آخر ٧ أيام',
    en: 'Invoices over the last 7 days',
  ),
  documents(ar: 'المستندات المرحّلة', en: 'Posted documents'),
  receipts(ar: 'سندات قبض الزبائن', en: 'Customer receipts'),
  supplierPayments(ar: 'سندات دفع الموردين', en: 'Supplier payments'),
  postedPurchases(ar: 'فواتير الشراء', en: 'Purchase invoices'),
  noDocuments(
    ar: 'لا توجد مستندات مرحّلة في هذه الفترة',
    en: 'No posted documents in this period',
  ),
  voucherLog(ar: 'سجل السندات', en: 'Voucher history'),
  purchaseLog(ar: 'سجل المشتريات', en: 'Purchase history'),
  quickActions(ar: 'إجراءات سريعة', en: 'Quick actions'),
  salesLog(ar: 'سجل المبيعات', en: 'Sales history'),
  noSales(ar: 'لا توجد فواتير في هذه الفترة', en: 'No invoices in this period'),
  followUp(ar: 'للمتابعة الآن', en: 'Current follow-up'),
  lowStock(ar: 'دون حد المخزون', en: 'Low stock'),
  stockUnit(ar: 'حسب الصنف والمستودع', en: 'Item and warehouse pairs'),
  inbound(ar: 'تحويلات واردة', en: 'Inbound transfers'),
  inTransit(ar: 'في الطريق إلى الفرع', en: 'In transit to this branch'),
  purchases(ar: 'مسودات المشتريات', en: 'Purchase drafts'),
  vouchers(ar: 'مسودات السندات', en: 'Voucher drafts'),
  shift(ar: 'ورديتي', en: 'My shift'),
  openPos(ar: 'فتح نقطة البيع', en: 'Open register'),
  resume(ar: 'متابعة البيع', en: 'Resume checkout'),
  shiftSales(ar: 'فواتير الوردية {count}', en: 'Shift invoices {count}'),
  active(ar: 'وردية مفتوحة', en: 'Shift open'),
  closed(ar: 'لا توجد وردية مفتوحة في الفرع', en: 'No open shift here'),
  purchase(ar: 'فاتورة شراء', en: 'New purchase'),
  receipt(ar: 'سند قبض', en: 'New receipt'),
  payment(ar: 'سند دفع', en: 'New payment'),
  transfer(ar: 'تحويل مخزون', en: 'New transfer'),
  shifts(ar: 'سجل الورديات', en: 'Shift history'),
  reports(ar: 'التقارير', en: 'Reports'),
  journal(ar: 'دفتر اليومية', en: 'Journal'),
  noAvailableCardsTitle(
    ar: 'لا توجد مؤشرات متاحة حالياً',
    en: 'No indicators are available yet',
  ),
  noAvailableCardsDescription(
    ar: 'استخدم قائمة التطبيق لفتح الصفحات المتاحة.',
    en: 'Use the app menu to open available pages.',
  ),
  financialAccountsTitle(ar: 'الحسابات المالية', en: 'Financial accounts'),
  cashboxesTitle(ar: 'الصناديق وعملاتها', en: 'Cashboxes and currencies'),
  banksTitle(ar: 'البنوك والحسابات البنكية', en: 'Banks and bank accounts'),
  suppliersTitle(ar: 'الموردون', en: 'Suppliers'),
  customersTitle(ar: 'الزبائن', en: 'Customers'),
  organizationTitle(ar: 'الفروع والمستودعات', en: 'Branches & warehouses'),
  organizationDescription(
    ar: 'إدارة الفروع ومستودعات المتجر.',
    en: 'Manage store branches and warehouses.',
  ),
  systemSettingsTitle(ar: 'إعدادات النظام', en: 'System settings'),
  systemSettingsDescription(
    ar: 'قراءة مفاتيح النظام ونطاقاتها.',
    en: 'Read system settings and their scope.',
  );

  const HomeKeys({required this.ar, required this.en});

  @override
  final String ar;

  @override
  final String en;

  @override
  String get key => 'home.$name';
}
