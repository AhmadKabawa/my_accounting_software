import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum PosFloorKeys implements AppKey {
  orders('طلبات الصالة', 'Floor orders'),
  count('طلبات الصالة · {count}', 'Floor orders · {count}'),
  stale('طلبات الصالة · {count} (قديم)', 'Floor orders · {count} (stale)'),
  results('نتائج البحث', 'Results'),
  waiting('بانتظار الاستلام في الفرع', 'Waiting in branch'),
  orderNo('رقم الطلب', 'Order number'),
  order('طلب رقم {number}', 'Order #{number}'),
  sentAt('وقت الإرسال', 'Sent'),
  expires('تنتهي المهلة', 'Expires'),
  staff('موظف البيع', 'Sales staff'),
  customer('الزبون', 'Customer'),
  lines('البنود', 'Lines'),
  pieces('القطع', 'Pieces'),
  summary('{lines} بنود · {pieces} قطع', '{lines} lines · {pieces} pieces'),
  empty('لا توجد طلبات صالة', 'No floor orders'),
  noResults('لا توجد طلبات مطابقة', 'No matching orders'),
  sent('بانتظار الاستلام', 'Waiting'),
  claimed('استلمته', 'Claimed by you'),
  claim('استلام ومراجعة البنود', 'Claim and review items'),
  resume('استعادة الطلب', 'Resume order'),
  openTab('فتح تبويب البيع', 'Open sale tab'),
  release('تحرير الاستلام', 'Release order'),
  confirm(
    'إعادة الطلب إلى قائمة الانتظار وإغلاق تبويبه؟',
    'Return the order to the queue and close its tab?',
  ),
  sendBack('إعادة إلى الموظف', 'Return to staff'),
  reason('سبب الإعادة', 'Return reason'),
  invalidReason(
    'أدخل سبباً من ١ إلى ٣٠٠ حرف',
    'Enter a reason of 1–300 characters',
  ),
  unknownPrice('السعر غير متحقق منه', 'Price unverified'),
  changed('تغير السعر', 'Price changed'),
  converted('قورنت الأسعار بعد التحويل', 'Compared after conversion'),
  noRate(
    'تعذر التحقق من السعر لغياب سعر الصرف',
    'Cannot verify price without an exchange rate',
  ),
  noPrice('تعذر التحقق لنقص السعر', 'Cannot compare missing prices'),
  stock('راجع التوفر', 'Check availability'),
  otherStock('متاح في مستودع آخر', 'Available in another warehouse'),
  unavailable('صنف غير قابل للإضافة', 'Cannot add this variant'),
  variant('الصنف {id} · الكمية {qty}', 'Variant {id} · Qty {qty}'),
  retry('إعادة المحاولة', 'Retry'),
  scope('تحقق من الفرع والوردية المفتوحة', 'Check the branch and open shift'),
  listDenied('قائمة الأسعار غير مسموحة', 'Price list not allowed'),
  collision('تحقق من تبويب البيع المرتبط', 'Check the linked sale tab'),
  outdated(
    'تغيرت حالة الطلب. حدّث الصندوق',
    'Order status changed. Refresh the inbox',
  ),
  incomplete('تعذر استكمال جميع الأصناف', 'Could not load all variants');

  const PosFloorKeys(this.ar, this.en);
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'posFloor.$name';
}
