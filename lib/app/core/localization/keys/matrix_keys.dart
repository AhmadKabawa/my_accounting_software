import 'package:accounting_software/app/core/localization/translations/app_key.dart';

/// Texts of the shared matrix editor (`AppMatrixEditor`).
enum MatrixKeys implements AppKey {
  apply(ar: 'تطبيق', en: 'Apply'),
  applyTo(ar: 'تطبيق على…', en: 'Apply to…'),
  close(ar: 'إغلاق', en: 'Close'),

  sectionOperation(ar: 'العملية', en: 'Operation'),
  sectionScope(ar: 'النطاق', en: 'Scope'),
  sectionOverwrite(ar: 'الاستبدال', en: 'Overwrite'),

  opSet(ar: 'تعيين قيمة', en: 'Set value'),
  opAdd(ar: 'زيادة / نقصان', en: 'Add / subtract'),
  opPercent(ar: 'نسبة %', en: 'Percent'),
  opGenerate(ar: 'توليد تلقائي', en: 'Auto-generate'),

  valueLabel(ar: 'القيمة', en: 'Value'),
  amountLabel(
    ar: 'المقدار (سالب للنقصان)',
    en: 'Amount (negative to subtract)',
  ),
  percentLabel(
    ar: 'النسبة % (سالبة للتخفيض)',
    en: 'Percent (negative to reduce)',
  ),

  scopeAll(ar: 'الكل', en: 'All'),
  scopeSelection(ar: 'المحدد', en: 'Selected'),
  scopeRow(ar: 'الصف', en: 'Row'),
  scopeColumn(ar: 'العمود', en: 'Column'),

  overwriteEmptyOnly(ar: 'الفارغ فقط', en: 'Empty only'),
  overwriteSkipManual(ar: 'دون المعدَّل يدوياً', en: 'Keep manual edits'),
  overwriteAll(ar: 'الكل (استبدال)', en: 'Replace all'),

  undo(ar: 'تراجع', en: 'Undo'),
  redo(ar: 'إعادة', en: 'Redo'),
  selectMode(ar: 'وضع التحديد', en: 'Selection mode'),
  pasteFromClipboard(ar: 'لصق من جدول', en: 'Paste from a spreadsheet'),
  scanMode(ar: 'وضع المسح', en: 'Scan mode'),
  scanLabel(ar: 'امسح الباركود', en: 'Scan the barcode'),
  scanDone(ar: 'اكتمل المسح', en: 'Scan complete'),

  menuFillRow(ar: 'تعبئة هذا الصف', en: 'Fill this row'),
  menuFillColumn(ar: 'تعبئة هذا العمود', en: 'Fill this column'),
  menuSelectRow(ar: 'تحديد الصف', en: 'Select row'),
  menuSelectColumn(ar: 'تحديد العمود', en: 'Select column'),
  menuDisable(ar: 'تعطيل', en: 'Disable'),
  menuEnable(ar: 'تفعيل', en: 'Enable'),
  menuMore(ar: 'خيارات', en: 'Options'),

  enableCell(ar: 'تفعيل الخلية', en: 'Enable cell'),
  disableSelected(ar: 'تعطيل المحدد', en: 'Disable selected'),
  clearSelection(ar: 'مسح التحديد', en: 'Clear selection'),
  selectedCount(ar: 'محدد', en: 'selected'),
  lockedCell(
    ar: 'هذه التركيبة ثابتة ولا يمكن تعطيلها',
    en: 'This combination is fixed and cannot be disabled',
  ),

  autoPending(ar: 'تلقائي عند الحفظ', en: 'Auto on save'),
  completion(ar: 'مكتمل', en: 'complete'),
  cellsWithErrors(ar: 'خلايا بها أخطاء', en: 'cells with errors'),

  errorNumber(ar: 'أدخل رقماً صحيحاً أو عشرياً', en: 'Enter a valid number'),
  errorInteger(ar: 'أدخل عدداً صحيحاً', en: 'Enter a whole number'),
  errorDigits(ar: 'أرقام فقط', en: 'Digits only'),
  errorDuplicate(
    ar: 'القيمة مكررة في الجدول',
    en: 'Duplicate value in the table',
  ),
  errorTaken(
    ar: 'القيمة مستخدمة في مكان آخر',
    en: 'Value is already used elsewhere',
  ),

  resultChanged(ar: 'تم تعديل', en: 'Changed'),
  resultNothing(ar: 'لا توجد خلايا مطابقة', en: 'No matching cells'),
  resultInvalid(ar: 'القيمة غير صالحة', en: 'Invalid value'),
  resultUnique(
    ar: 'القيمة الفريدة لا تُعطى لعدة خلايا؛ استخدم التوليد التلقائي أو المسح',
    en: 'A unique value cannot go to several cells; use auto-generate or scan',
  ),
  resultPasted(ar: 'تم لصق', en: 'Pasted'),
  resultPasteEmpty(ar: 'الحافظة فارغة', en: 'The clipboard is empty');

  const MatrixKeys({required this.ar, required this.en});

  @override
  final String ar;
  @override
  final String en;

  @override
  String get key => 'matrix.$name';
}
