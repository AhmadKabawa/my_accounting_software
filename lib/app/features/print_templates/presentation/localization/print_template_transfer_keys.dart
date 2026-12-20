import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum PrintTemplateTransferKeys implements AppKey {
  importJson(ar: 'استيراد JSON من الحافظة', en: 'Import JSON from clipboard'),
  exportJson(ar: 'نسخ JSON', en: 'Copy JSON'),
  pasteJson(ar: 'الصق محتوى ملف JSON هنا', en: 'Paste JSON file contents here'),
  reviewImport(ar: 'معاينة الاستيراد', en: 'Review import'),
  importSummary(ar: 'ملخص القالب المستورد', en: 'Imported template summary'),
  missingAssets(ar: 'مفاتيح الصور غير المتاحة', en: 'Missing image keys'),
  nameConflict(ar: 'يوجد قالب بالاسم نفسه؛ اختر الاسم البديل لتأكيد الاستيراد.', en: 'A template with this name exists. Choose the suggested name to confirm import.'),
  useSuggestedName(ar: 'استخدام الاسم البديل', en: 'Use suggested name'),
  confirmImport(ar: 'حفظ كقالب جديد', en: 'Save as new template'),
  unsupportedVersion(ar: 'إصدار JSON أحدث من الإصدار المدعوم.', en: 'This JSON format or codec version is newer than the supported version.'),
  fileTooLarge(ar: 'حجم الملف يتجاوز الحد الأقصى 256 KiB.', en: 'The file exceeds the 256 KiB size limit.'),
  invalidImport(ar: 'ملف JSON غير صالح أو غير مدعوم.', en: 'The JSON file is invalid or unsupported.'),
  importSaved(ar: 'تم حفظ القالب المستورد.', en: 'Imported template saved.'),
  importSaveFailed(ar: 'تعذر الحفظ؛ بقي القالب المستورد في المسودة.', en: 'Save failed; the imported template remains in the draft.'),
  cancel(ar: 'إلغاء', en: 'Cancel'),
  fileImportUnavailable(ar: 'اختيار الملفات والتنزيل المباشر غير متاحين بعد؛ استخدم النسخ واللصق.', en: 'Native file selection and download are not available yet; use copy and paste.');

  const PrintTemplateTransferKeys({required this.ar, required this.en});
  @override final String ar;
  @override final String en;
  @override String get key => 'printtemplatetransfer.$name';
}
