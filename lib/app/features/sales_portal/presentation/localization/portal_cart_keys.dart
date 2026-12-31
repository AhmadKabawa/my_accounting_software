import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum PortalCartKeys implements AppKey {
  cart(ar: 'السلة', en: 'Cart'),
  cartCount(ar: 'السلة ({count})', en: 'Cart ({count})'),
  orders(ar: 'طلباتي اليوم', en: 'My orders today'),
  newCart(ar: 'سلة جديدة', en: 'New cart'),
  send(ar: 'إرسال للكاشير', en: 'Send to cashier'),
  cancelOrder(ar: 'إلغاء الطلب', en: 'Cancel order'),
  cancelPrompt(ar: 'هل تريد إلغاء هذا الطلب؟', en: 'Cancel this order?'),
  discard(ar: 'ترك التعديلات غير المحفوظة؟', en: 'Discard unsaved changes?'),
  remove(ar: 'إزالة الصنف', en: 'Remove item'),
  removePrompt(
    ar: 'هل تريد إزالة هذا الصنف من السلة؟',
    en: 'Remove this item from the cart?',
  ),
  more(ar: 'زيادة الكمية', en: 'Increase quantity'),
  less(ar: 'إنقاص الكمية', en: 'Decrease quantity'),
  empty(
    ar: 'أضف صنفاً من الكتالوج للبدء',
    en: 'Choose an item from the catalog to get started',
  ),
  note(ar: 'ملاحظة للكاشير', en: 'Note to cashier'),
  customer(ar: 'الزبون', en: 'Customer'),
  customerHint(
    ar: 'اكتب حرفين من الاسم أو الهاتف',
    en: 'Enter at least two characters of a name or phone',
  ),
  newCustomer(ar: 'إضافة زبون', en: 'Add customer'),
  phone(ar: 'الهاتف', en: 'Phone'),
  customerName(ar: 'اسم الزبون', en: 'Customer name'),
  checkPhone(
    ar: 'تحقق من الزبون بالبحث برقم الهاتف قبل إعادة المحاولة',
    en: 'Search by phone to verify the customer before trying again',
  ),
  total(ar: 'الإجمالي التقريبي', en: 'Estimated total'),
  pending(ar: 'احفظ لتحديث الإجمالي', en: 'Save to refresh the estimate'),
  orderNo(ar: 'رقم الطلب', en: 'Order number'),
  sentAt(ar: 'وقت الإرسال', en: 'Sent at'),
  expires(ar: 'ينتهي في', en: 'Expires at'),
  status(ar: 'الحالة', en: 'Status'),
  pieces(ar: 'القطع', en: 'Pieces'),
  lines(ar: 'البنود', en: 'Lines'),
  all(ar: 'الكل', en: 'All'),
  noMatch(ar: 'لا طلبات مطابقة', en: 'No matching orders'),
  noOrders(ar: 'لا طلبات اليوم', en: 'No orders today'),
  search(ar: 'البحث برقم الطلب', en: 'Search by order number'),
  open(ar: 'قيد التجهيز', en: 'Preparing'),
  sent(ar: 'بانتظار الكاشير', en: 'Awaiting cashier'),
  claimed(ar: 'لدى الكاشير', en: 'With cashier'),
  converted(ar: 'تم البيع', en: 'Sold'),
  returned(ar: 'مُعاد', en: 'Returned'),
  cancelled(ar: 'ملغى', en: 'Cancelled'),
  expired(ar: 'منتهٍ', en: 'Expired'),
  unavailable(ar: 'الصنف غير متاح', en: 'Item unavailable'),
  insufficient(ar: 'المخزون غير كافٍ', en: 'Insufficient stock'),
  invalid(
    ar: 'تحقق من الأصناف والكميات قبل الإرسال',
    en: 'Check items and quantities before sending',
  ),
  invalidCustomer(
    ar: 'اختر زبوناً صالحاً أو امسح الاختيار',
    en: 'Select a valid customer or clear the selection',
  ),
  limit(
    ar: 'الحد الأقصى ٢٠٠ صنف و٩٩٩٩ لكل صنف',
    en: 'Maximum 200 items and 9999 units per item',
  ),
  reconcile(
    ar: 'تحقّق من نسخة الخادم قبل المتابعة',
    en: 'Check the server version before continuing',
  ),
  reload(ar: 'تحميل نسخة الخادم', en: 'Load server version'),
  close(ar: 'إغلاق السلة', en: 'Close cart');

  const PortalCartKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'portalCart.$name';
}
