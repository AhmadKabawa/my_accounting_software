import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum BarcodePrintKeys implements AppKey {
  title(ar: 'طباعة ملصقات الباركود', en: 'Print barcode labels'),
  selectVariants(ar: 'اختر المتغيرات', en: 'Select variants'),
  outputMedia(ar: 'وسيط الطباعة', en: 'Output media'),
  mediaLabel(ar: 'لصاقة 50 × 30 مم', en: 'Label 50 × 30 mm'),
  mediaA4(ar: 'ورقة A4', en: 'A4 sheet'),
  mediaRoll(ar: 'رول مستمر 50 مم', en: 'Continuous roll 50 mm'),
  copies(ar: 'عدد النسخ لكل ملصق', en: 'Copies per label'),
  copiesRequired(ar: 'أدخل عدد النسخ.', en: 'Enter the number of copies.'),
  totalLabels(ar: 'إجمالي الملصقات: {count}', en: 'Total labels: {count}'),
  overLimit(
    ar: 'تجاوزت حدود الطباعة. الحد الأقصى {maxCopies} نسخة لكل ملصق و{maxTotal} ملصق إجمالاً.',
    en: 'Print limit exceeded. Maximum {maxCopies} copies per label and {maxTotal} labels total.',
  ),
  print(ar: 'طباعة', en: 'Print'),
  printLabels(ar: 'طباعة الملصقات', en: 'Print labels'),
  saveFirst(
    ar: 'احفظ التغييرات أولاً قبل الطباعة.',
    en: 'Save changes before printing.',
  ),
  unsupported(
    ar: 'الطباعة غير مدعومة على هذه المنصة.',
    en: 'Printing is not supported on this platform.',
  ),
  noEligibleVariants(
    ar: 'لا توجد متغيرات بباركود أساسي محفوظ صالح للطباعة.',
    en: 'No variants have a saved primary barcode eligible for printing.',
  ),
  noSelection(
    ar: 'اختر متغيراً واحداً على الأقل.',
    en: 'Select at least one variant.',
  ),
  dispatched(
    ar: 'تم إرسال الملصقات إلى نافذة الطباعة.',
    en: 'Labels were sent to the print dialog.',
  ),
  dispatchedWithSkipped(
    ar: 'تم إرسال الملصقات، واستُبعد {count} باركود غير صالح.',
    en: 'Labels were sent; {count} invalid barcodes were skipped.',
  ),
  allSkipped(
    ar: 'لم يُطبع أي ملصق؛ استُبعدت {count} باركودات غير صالحة.',
    en: 'No labels were printed; {count} invalid barcodes were skipped.',
  ),
  failedWithSkipped(
    ar: 'تعذرت الطباعة، واستُبعد {count} باركود غير صالح.',
    en: 'Printing failed; {count} invalid barcodes were skipped.',
  ),
  nothingPrintable(
    ar: 'لا توجد ملصقات تحتوي على باركود قابل للترميز.',
    en: 'No labels contain an encodable barcode.',
  ),
  failed(ar: 'تعذرت طباعة الملصقات.', en: 'Could not print the labels.');

  const BarcodePrintKeys({required this.ar, required this.en});

  @override
  final String ar;

  @override
  final String en;

  @override
  String get key => 'cat02.barcode_print.$name';
}
