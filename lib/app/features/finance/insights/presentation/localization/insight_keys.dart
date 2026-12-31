import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum InsightKeys implements AppKey {
  title(ar: 'مالية الفرع', en: 'Branch finances'),
  directory(ar: 'دليل المالية', en: 'Finance directory'),
  full(ar: 'التقرير المالي', en: 'Financial report'),
  balances(ar: 'أرصدة الحسابات الآن', en: 'Account balances now'),
  income(ar: 'صافي ربح الفرع', en: 'Branch net income'),
  sales(ar: 'صافي المبيعات', en: 'Net sales'),
  vouchers(ar: 'السندات المرحّلة', en: 'Posted vouchers'),
  movement(ar: 'حركة المستودعات', en: 'Warehouse activity'),
  stock(ar: 'المخزون الحالي', en: 'On hand now'),
  valuation(ar: 'قيمة المخزون الآن', en: 'Stock value now'),
  cash(ar: 'صندوق', en: 'Cashbox'),
  bank(ar: 'بنك', en: 'Bank'),
  revenue(ar: 'الإيرادات', en: 'Revenue'),
  expense(ar: 'المصروفات', en: 'Expenses'),
  margin(ar: 'مجمل ربح المبيعات', en: 'Gross sales profit'),
  received(ar: 'مقبوض', en: 'Received'),
  paid(ar: 'مدفوع', en: 'Paid'),
  reversedIn(ar: 'عكس وارد', en: 'Reversal in'),
  reversedOut(ar: 'عكس صادر', en: 'Reversal out'),
  sold(ar: 'مبيع', en: 'Sold'),
  purchased(ar: 'وارد مشتريات', en: 'Purchased'),
  balance(ar: 'الرصيد', en: 'Balance'),
  day(ar: 'يوم', en: 'Day'),
  month(ar: 'شهر', en: 'Month'),
  year(ar: 'سنة', en: 'Year'),
  anchor(ar: 'تاريخ ضمن الفترة', en: 'Date in period'),
  reference(ar: 'تاريخ للمقارنة', en: 'Comparison date'),
  compare(ar: 'قارن بفترة', en: 'Compare periods'),
  stop(ar: 'إلغاء المقارنة', en: 'Stop comparing'),
  refresh(ar: 'تحديث', en: 'Refresh'),
  scope(ar: '{start} – {end}', en: '{start} – {end}'),
  now(ar: 'رصيد حالي مستقل عن الفترة', en: 'Current snapshot, independent of period'),
  current(ar: 'الفترة المختارة', en: 'Selected period'),
  previous(ar: 'فترة المقارنة', en: 'Comparison period'),
  delta(ar: 'الفرق', en: 'Change'),
  more(ar: 'عرض المزيد', en: 'Show more'),
  less(ar: 'عرض أقل', en: 'Show less'),
  loading(ar: 'جارٍ التحميل…', en: 'Loading…'),
  empty(ar: 'لا بيانات في هذا النطاق', en: 'No data in this scope'),
  missing(ar: 'تعذّرت القراءة أو البيانات ناقصة', en: 'Unavailable or incomplete'),
  fx(ar: 'الإجمالي التقريبي بسعر الدفتر الحالي', en: 'Approximate total at current book rates'),
  noRate(ar: 'تعذّر احتساب المقابل الكامل', en: 'Full conversion unavailable'),
  noTarget(ar: 'حدّد عملات العرض في الإعدادات لرؤية الإجمالي المحوّل.', en: 'Set display currencies in settings for converted totals.'),
  ledgerHint(ar: 'بالعملة الأساسية من قيود الفرع دون إقفال السنة أو القيود العامة.', en: 'Base currency, excluding year-end closing and unassigned entries.'),
  salesHint(ar: 'بعد المرتجعات، دون الضريبة وفروق التقريب. مجمل الربح لا يخصم مصروفات التشغيل.', en: 'After returns, excluding tax and rounding. Gross profit excludes operating expenses.'),
  voucherHint(ar: 'سطور السندات المرحّلة بتوقيت الجهاز. تظهر سطور العكس منفصلة. لا تشمل كل حركات الخزينة.', en: 'Posted voucher lines in device time. Reversals appear separately. Other treasury movements are excluded.'),
  movementHint(ar: 'الكميات قبل المرتجعات، بحسب وحدة الصنف والمستودع.', en: 'Gross quantities before returns, by item unit and warehouse.'),
  stockHint(ar: 'الكميات الفعلية بما فيها المحجوز.', en: 'On-hand quantities including reservations.'),
  valuationHint(ar: 'قيمة الكميات الحالية بمتوسط التكلفة لكل عملة.', en: 'On-hand stock at average cost by currency.'),
  balanceHint(ar: 'حسابات الفرع فقط، بما فيها الحسابات غير النشطة. لا تشمل الحسابات العامة.', en: 'Branch accounts including inactive accounts. Unassigned accounts excluded.'),
  records(ar: 'فتح السجل الكامل', en: 'Open full register'),
  daily(ar: 'التفصيل اليومي للفترة المختارة', en: 'Daily breakdown for selected period'),
  details(ar: 'التفاصيل', en: 'Details'),
  readAt(ar: 'وقت الطلب {time}', en: 'Requested at {time}'),
  unitValue(ar: '{value} {unit}', en: '{value} {unit}');

  const InsightKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'financeInsights.$name';
}
