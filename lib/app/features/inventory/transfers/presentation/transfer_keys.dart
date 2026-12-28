import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import '../domain/stock_transfer.dart';

enum TransferKeys implements AppKey {
  title(ar: 'التحويلات بين المستودعات', en: 'Stock transfers'),
  detail(ar: 'تفاصيل التحويل', en: 'Transfer details'),
  add(ar: 'تحويل جديد', en: 'New transfer'),
  number(ar: 'رقم التحويل', en: 'Transfer number'),
  from(ar: 'من المستودع', en: 'Source warehouse'),
  to(ar: 'إلى المستودع', en: 'Destination warehouse'),
  status(ar: 'الحالة', en: 'Status'),
  date(ar: 'تاريخ الطلب', en: 'Request date'),
  notes(ar: 'ملاحظات', en: 'Notes'),
  items(ar: 'عدد البنود', en: 'Line count'),
  pieces(ar: 'مجموع القطع', en: 'Total pieces'),
  product(ar: 'المنتج', en: 'Product'),
  draft(ar: 'مسودة', en: 'Draft'),
  approved(ar: 'موافق', en: 'Approved'),
  transit(ar: 'بالطريق', en: 'In transit'),
  received(ar: 'مستلم', en: 'Received'),
  cancelled(ar: 'ملغى', en: 'Cancelled'),
  outgoing(ar: 'صادر', en: 'Outgoing'),
  incoming(ar: 'وارد', en: 'Incoming'),
  direction(ar: 'الاتجاه', en: 'Direction'),
  requested(ar: 'المطلوب', en: 'Requested'),
  available(ar: 'المتاح', en: 'Available'),
  shipped(ar: 'المشحون', en: 'Shipped'),
  damaged(ar: 'التالف', en: 'Damaged'),
  missing(ar: 'الناقص', en: 'Missing'),
  approve(ar: 'موافقة', en: 'Approve'),
  ship(ar: 'شحن', en: 'Ship'),
  receive(ar: 'استلام', en: 'Receive'),
  cancel(ar: 'إلغاء التحويل', en: 'Cancel transfer'),
  removeLine(ar: 'إزالة البند', en: 'Remove line'),
  delete(ar: 'حذف المسودة', en: 'Delete draft'),
  save(ar: 'حفظ مسودة', en: 'Save draft'),
  edit(ar: 'تعديل المسودة', en: 'Edit draft'),
  deleted(ar: 'حُذفت المسودة', en: 'Draft deleted'),
  empty(ar: 'لا توجد تحويلات', en: 'No transfers'),
  noResults(ar: 'لا توجد تحويلات مطابقة', en: 'No matching transfers'),
  clearFilters(ar: 'عدّل الفلاتر', en: 'Change filters'),
  unavailable(ar: 'غير متاح', en: 'Unavailable'),
  unknownBarcode(ar: 'باركود غير معروف', en: 'Unknown barcode'),
  invalidWarehouse(ar: 'اختر مستودعين مختلفين ومصرّحاً بهما', en: 'Select two different authorized warehouses'),
  confirmChange(ar: 'سيعاد جلب المتاح للمستودع الجديد مع الاحتفاظ بالبنود', en: 'Availability will be refreshed for the new source; lines will remain'),
  confirmShip(ar: 'لا يمكن إلغاء التحويل بعد الشحن', en: 'A shipped transfer cannot be cancelled'),
  confirmCancel(ar: 'هل تريد إلغاء هذا التحويل؟', en: 'Cancel this transfer?'),
  confirmDelete(ar: 'هل تريد حذف المسودة؟', en: 'Delete this draft?'),
  confirmApprove(ar: 'هل تريد الموافقة على التحويل؟', en: 'Approve this transfer?'),
  unitCost(ar: 'تكلفة الوحدة', en: 'Unit cost'),
  lossValue(ar: 'قيمة الخسارة', en: 'Loss value'),
  costCurrencyUnknown(ar: 'عملة التكلفة غير مؤكدة', en: 'Cost currency is not confirmed'),
  noColor(ar: 'بلا لون', en: 'No color'),
  noSize(ar: 'بلا مقاس', en: 'No size'),
  refresh(ar: 'تحديث', en: 'Refresh'),
  actor(ar: 'المنفّذ', en: 'Actor'),
  receivedQuantity(ar: 'المستلم', en: 'Received quantity');

  const TransferKeys({required this.ar, required this.en});
  @override
  final String ar, en;
  @override
  String get key => 'stockTransfer.$name';

  static TransferKeys forStatus(TransferStatus status) => switch (status) {
    TransferStatus.draft => draft,
    TransferStatus.approved => approved,
    TransferStatus.inTransit => transit,
    TransferStatus.received => received,
    TransferStatus.cancelled => cancelled,
  };
}
