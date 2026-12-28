import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum PosCounterKeys implements AppKey {
  autoPrint('طباعة الإيصال', 'Print receipt'),
  roll58('58 مم', '58 mm'),
  roll80('80 مم', '80 mm'),
  unsavedPrint(
    'تعذّر حفظ إعداد الطباعة. سيُستخدم لهذه البيعة فقط.',
    'Print setting could not be saved. It will apply to this sale only.',
  ),
  splitTitle('تفاصيل الدفع', 'Payment details'),
  tender('دفعة {number}', 'Payment {number}'),
  received('المبلغ المستلم', 'Amount received'),
  payRest('تعبئة المتبقي', 'Fill remainder'),
  changeDue('يُردّ للزبون', 'Return to customer'),
  changeSource('من دفعة', 'From payment'),
  changeDrawer('صندوق الباقي', 'Change drawer'),
  changeEdit('تعديل الباقي', 'Edit change'),
  keypad('لوحة الأرقام', 'Keypad'),
  settled('اكتمل المبلغ', 'Fully covered'),

  paymentHelp(
    'أدخل الجزء المدفوع ثم أضف دفعة للباقي',
    'Enter the first amount, then add a payment for the rest',
  ),
  addDiscount('إضافة حسم', 'Add discount'),
  lineSavings('حسومات السطور', 'Line discounts'),

  categories('التصنيفات', 'Categories'),
  findCategory('ابحث في التصنيفات', 'Search categories'),
  choose('لون ومقاس', 'Options'),
  showSizes('توسيع الكل', 'Expand all'),
  hideSizes('طيّ الكل', 'Collapse all'),
  fromPrice('ابتداءً من', 'From'),
  closeTab('إغلاق السلة', 'Close basket'),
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
