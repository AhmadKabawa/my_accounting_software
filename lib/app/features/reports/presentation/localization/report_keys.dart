import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ReportKeys implements AppKey {
  title(ar: 'مركز التقارير', en: 'Reports center'),
  sales(ar: 'المبيعات الصافية', en: 'Net sales'),
  valuation(ar: 'قيمة المخزون', en: 'Inventory valuation'),
  profit(ar: 'الربح الإجمالي التشغيلي', en: 'Operational gross profit'),
  groups(ar: 'مجموعات النتائج', en: 'Result groups'),
  incompleteGroups(ar: 'مجموعات غير مكتملة', en: 'Incomplete groups'),
  scope(ar: 'حسب صلاحيات الوصول، ولكل عملة على حدة. الفترة بتوقيت المنشأة.', en: 'Within your access, per native currency. Dates use the business timezone.'),
  salesBasis(ar: 'صافي بعد الخصومات والمرتجعات، دون الضريبة والتقريب. المرتجع بتاريخ حدوثه وللكاشير الأصلي إن كان متاحاً.', en: 'Net of discounts and returns, excluding tax and rounding. Returns use their event date and original cashier when accessible.'),
  valuationBasis(ar: 'قيمة المخزون الحالي بمتوسط التكلفة. وجود تكلفة مجهولة يعني أن قيمة المستودع غير مكتملة.', en: 'Current stock at average cost. Unknown costs mean warehouse totals are incomplete.'),
  profitBasis(ar: 'ربح تشغيلي تقديري بالتكلفة التاريخية بنفس العملة؛ ليس صافي الربح المحاسبي. التكلفة الناقصة أو المختلفة تمنع حساب الربح.', en: 'Operational gross profit using historical cost in the same currency; not accounting net income. Missing or mixed cost prevents profit calculation.'),
  period(ar: 'الفترة (حتى 367 يوماً)', en: 'Period (up to 367 days)'),
  branch(ar: 'الفرع', en: 'Branch'),
  warehouse(ar: 'المستودع', en: 'Warehouse'),
  cashier(ar: 'الكاشير', en: 'Cashier'),
  cashierFilter(ar: 'اسم مستخدم الكاشير أو معرّفه (مطابق)', en: 'Cashier username or ID (exact)'),
  currency(ar: 'العملة', en: 'Currency'),
  dimension(ar: 'الفرع / المستودع', en: 'Branch / warehouse'),
  day(ar: 'التاريخ', en: 'Date'),
  gross(ar: 'المبيعات قبل المرتجعات', en: 'Sales before returns'),
  refunds(ar: 'المرتجعات', en: 'Returns'),
  net(ar: 'الصافي', en: 'Net sales'),
  cost(ar: 'التكلفة الصافية', en: 'Net cost'),
  amount(ar: 'القيمة', en: 'Value'),
  missing(ar: 'بنود غير مكتملة', en: 'Incomplete items'),
  unknown(ar: 'غير معروف', en: 'Unknown'),
  unassigned(ar: 'بلا كاشير معروف', en: 'No known cashier'),
  central(ar: 'مركزي', en: 'Central'),
  search(ar: 'ابحث بالفرع أو الكاشير أو المستودع أو العملة', en: 'Search branch, cashier, warehouse or currency'),
  empty(ar: 'لا توجد نتائج', en: 'No results'),
  emptyDetail(ar: 'لا سجلات مطابقة للفترة والنطاق الحاليين.', en: 'No records match the current period and scope.'),
  unavailable(ar: 'التقرير غير متاح؛ عقد الخادم لم يُنشر بعد.', en: 'Report unavailable; the server contract has not been deployed.'),
  denied(ar: 'لا تملك صلاحية عرض هذا التقرير.', en: 'You do not have permission to view this report.'),
  loadingAccess(ar: 'التحقق من صلاحية التقارير', en: 'Checking report access'),
  accessFailed(ar: 'تعذر التحقق من صلاحيات التقارير.', en: 'Could not verify report access.'),
  apply(ar: 'تطبيق', en: 'Apply');

  const ReportKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'reports.$name';
}
