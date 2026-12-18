import '../translations/app_key.dart';

enum PrintTemplateKeys implements AppKey {
  close(ar: 'إغلاق', en: 'Close'),
  tab(ar: 'الطباعة', en: 'Print'),
  copies(ar: 'النسخ', en: 'Copies'),
  ready(ar: 'جاهز', en: 'Ready'),
  readiness(ar: 'الجاهزية', en: 'Readiness'),
  noBarcode(ar: 'بلا باركود', en: 'Missing barcode'),
  noPrice(ar: 'بلا سعر', en: 'Missing price'),
  unavailable(ar: 'سعر غير متاح', en: 'Price unavailable'),
  rate(ar: 'سعر صرف ناقص', en: 'Missing exchange rate'),
  inactive(ar: 'متغير معطّل', en: 'Inactive variant'),
  stale(
    ar: 'بيانات القوالب قد تكون قديمة',
    en: 'Template data may be outdated',
  ),
  template(ar: 'القالب', en: 'Template'),
  noPrices(ar: 'بدون سعر', en: 'Without prices'),
  lists(ar: 'قوائم الأسعار', en: 'Price lists'),
  currencies(ar: 'العملات', en: 'Currencies'),
  nameOnly(ar: 'الاسم', en: 'Name'),
  code(ar: 'الرمز', en: 'Code'),
  parts(ar: 'الأجزاء', en: 'Parts'),
  percent(ar: 'مع النسب', en: 'With percentages'),
  select(ar: 'حدّد وحدات البيع للطباعة', en: 'Select sales units to print'),
  dialog(ar: 'فُتح حوار الطباعة', en: 'Print dialog opened'),
  sent(ar: 'أُرسلت مهمة الطباعة', en: 'Print job sent'),
  cancelled(ar: 'أُلغيت الطباعة', en: 'Printing cancelled'),
  blocked(
    ar: 'تعذّرت الطباعة، راجع المشاكل',
    en: 'Printing blocked. Review the issues',
  ),
  unsupported(
    ar: 'طريقة الطباعة غير مدعومة',
    en: 'Printing method unsupported',
  ),
  failed(ar: 'تعذّر إكمال مهمة الطباعة', en: 'Print job failed'),
  retryPage(ar: 'إعادة من الصفحة {page}', en: 'Retry from page {page}'),
  warning(ar: 'تحذير', en: 'Warning'),
  settings(ar: 'إعدادات الطباعة', en: 'Print settings'),
  save(ar: 'حفظ كقالب جديد', en: 'Save as new template'),
  duplicate(ar: 'نسخ قالب مدمج', en: 'Copy built-in template'),
  saved(ar: 'حُفظ القالب', en: 'Template saved'),
  reload(ar: 'أعد التحميل', en: 'Reload'),
  previous(ar: 'السابقة', en: 'Previous'),
  next(ar: 'التالية', en: 'Next'),
  preview(ar: 'معاينة', en: 'Preview'),
  label(ar: 'ملصق باركود', en: 'Barcode label'),
  priceTag(ar: 'بطاقة سعر', en: 'Price card'),
  sheet(ar: 'ورقة', en: 'Sheet'),
  status(ar: 'الحالة', en: 'Status'),
  loading(ar: 'جارٍ التحضير', en: 'Preparing'),
  test(ar: 'طباعة تجريبية', en: 'Test print'),
  reset(ar: 'إعادة الافتراضيات', en: 'Restore defaults'),
  receipt(ar: 'إيصال', en: 'Receipt'),
  document(ar: 'مستند', en: 'Document'),
  systemDialog(ar: 'حوار النظام', en: 'System dialog'),
  printer(ar: 'طابعة النظام', en: 'System printer'),
  serialPort(ar: 'المنفذ التسلسلي', en: 'Serial port'),
  webSerial(ar: 'المنفذ التسلسلي للويب', en: 'Web Serial'),
  baud(ar: 'سرعة الاتصال', en: 'Baud rate'),
  dots(ar: 'العرض بالنقاط', en: 'Width in dots'),
  dpi(ar: 'الدقة بالنقاط لكل بوصة', en: 'DPI'),
  cut(ar: 'القص', en: 'Cut'),
  offsetX(ar: 'الإزاحة الأفقية', en: 'Horizontal offset'),
  offsetY(ar: 'الإزاحة الرأسية', en: 'Vertical offset'),
  dialogOnly(
    ar: 'المتاح على هذا الجهاز حوار النظام فقط',
    en: 'Only the system dialog is available on this device',
  ),
  apply(ar: 'حفظ الإعدادات', en: 'Save settings'),
  configured(ar: 'حُفظت الإعدادات على الجهاز', en: 'Settings saved on device'),
  invalid(ar: 'راجع القيم المدخلة', en: 'Check the entered values'),
  limit(ar: 'تجاوزت حد النسخ', en: 'Copy limit exceeded'),
  copyName(ar: 'اسم القالب الجديد', en: 'New template name'),
  missing(ar: 'وحدة البيع غير متاحة', en: 'Sales unit unavailable'),
  layout(
    ar: 'راجع أبعاد القالب ومحتواه',
    en: 'Check template dimensions and content',
  ),
  label50x30(ar: 'ملصق 50 × 30', en: 'Label 50 × 30'),
  priceTag70x50(ar: 'بطاقة سعر 70 × 50', en: 'Price tag 70 × 50'),
  sheetA4TwoColumns(ar: 'A4 — عمودان', en: 'A4 — two columns'),
  sheetA4(ar: 'A4 — ٣×٨', en: 'A4 — 3×8');

  const PrintTemplateKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'print.template.$name';
}
