import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum StockReportKeys implements AppKey {
  overview(ar: 'نظرة عامة', en: 'Overview'),
  title(ar: 'المخزون والمستودعات', en: 'Inventory and warehouses'),
  all(
    ar: 'كل مستودعات الفرع المصرّح بها',
    en: 'All permitted branch warehouses',
  ),
  central(ar: 'مركزي', en: 'Central'),
  general(ar: 'عام', en: 'General'),
  shop(ar: 'صالة البيع', en: 'Shop floor'),
  returns(ar: 'مرتجعات', en: 'Returns'),
  available(ar: 'منتجات متاحة للبيع', en: 'Sellable products'),
  depleted(ar: 'منتجات نافدة', en: 'Out of stock products'),
  low(ar: 'حالات نقص · متغير ومستودع', en: 'Low variant / site pairs'),
  transit(ar: 'تحويلات بالطريق', en: 'Transfers in transit'),
  damaged(ar: 'منتجات تالفة', en: 'Damaged products'),
  incoming(ar: 'واردة', en: 'Inbound'),
  outgoing(ar: 'صادرة', en: 'Outbound'),
  sites(ar: 'المستودعات', en: 'Warehouses'),
  review(ar: 'يحتاج متابعة', en: 'Needs attention'),
  stock(
    ar: 'عند الحد أو دونه · الأعلى عجزاً أولاً',
    en: 'At or below minimum · largest relative gap first',
  ),
  transfers(ar: 'تحويلات بانتظار إجراء', en: 'Pending transfers'),
  drafts(ar: 'مسودات الجرد والتسويات', en: 'Count and adjustment drafts'),
  activity(ar: 'آخر حركات المخزون', en: 'Latest stock movements'),
  today(ar: 'اليوم', en: 'Today'),
  week(ar: '٧ أيام', en: '7 days'),
  month(ar: '٣٠ يوماً', en: '30 days'),
  loading(ar: 'جارٍ التحديث…', en: 'Refreshing…'),
  failed(ar: 'تعذّر تحديث هذا القسم', en: 'Section unavailable'),
  empty(ar: 'لا توجد سجلات مطابقة', en: 'No matching records'),
  denied(
    ar: 'النطاق غير متاح لهذا الحساب',
    en: 'Scope unavailable to this account',
  ),
  stale(
    ar: 'البيانات قديمة · آخر قراءة ناجحة {time}',
    en: 'Out of date · last successful read {time}',
  ),
  refresh(ar: 'تحديث', en: 'Refresh'),
  time(ar: 'آخر تحديث {time}', en: 'Updated {time}'),
  limit(
    ar: 'المتاح {qty} · الحد {min} {unit}',
    en: 'Available {qty} · minimum {min} {unit}',
  ),
  approve(ar: 'بانتظار الموافقة', en: 'Pending approval'),
  ship(ar: 'بانتظار الشحن', en: 'Awaiting shipment'),
  receive(ar: 'بانتظار الاستلام', en: 'Awaiting receipt'),
  draft(ar: 'مسودة', en: 'Draft'),
  next(ar: 'التالي', en: 'Next'),
  previous(ar: 'السابق', en: 'Previous'),
  levels(ar: 'حدود إعادة الطلب', en: 'Reorder levels'),
  open(ar: 'فتح السجل', en: 'Open record'),
  source(ar: 'المصدر', en: 'Source');

  const StockReportKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'stockReport.$name';
}
