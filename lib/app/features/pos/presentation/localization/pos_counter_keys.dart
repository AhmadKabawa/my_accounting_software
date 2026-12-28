import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum PosCounterKeys implements AppKey {
  split('تقسيم أو عملة أخرى', 'Split or other currency'),
  onCredit('بيع آجل', 'On credit'),
  exactCash('تأكيد النقدي · Enter', 'Confirm cash · Enter'),
  exactCard('تأكيد البطاقة · Enter', 'Confirm card · Enter'),
  price('سعر الوحدة', 'Unit price'),
  subtotal('قبل الحسم', 'Before discount'),
  net('بعد الحسم', 'After discount'),
  invoice('حسم الفاتورة', 'Invoice discount'),
  scan('مسح أو بحث · F2', 'Scan or search · F2'),
  basketTools('خيارات السلة', 'Basket options'),
  shiftTools('الوردية', 'Shift'),
  sales('المبيعات', 'Sales'),
  draft('مسودة فقط • ليست فاتورة', 'DRAFT ONLY • NOT AN INVOICE'),
  printDraft('طباعة مسودة', 'Print draft'),
  reprint('آخر إيصال', 'Last receipt'),
  printError('تعذّرت الطباعة', 'Printing failed'),
  gift('إيصال هدية', 'Gift receipt'),
  limit(
    'بلغ البحث حدّ الخادم. ضيّق النتائج.',
    'Server limit reached. Refine the search.',
  ),
  loadingStars('جارٍ البحث عن المفضلة…', 'Finding favorites…'),
  noStars('لا توجد مفضلة مطابقة', 'No matching favorites'),
  checkScan('أغلق الدفع لإضافة منتج بالماسح', 'Close payment to scan an item'),
  percentBase(
    'أساس النسبة قبل حسومات السطور',
    'Percentage base before line discounts',
  ),
  checkPrice('فحص السعر', 'Price check'),
  checkHint('امسح للفحص فقط دون إضافة', 'Scan to check without adding');

  const PosCounterKeys(this.ar, this.en);
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'posCounter.$name';
}
