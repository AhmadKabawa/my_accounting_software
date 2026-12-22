import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum PrintTemplateEditorKeys implements AppKey {
  samplePreview(ar: 'معاينة ببيانات تجريبية', en: 'Preview with sample data'),
  editor(ar: 'محرر القوالب', en: 'Template editor'),
  structure(ar: 'بنية القالب', en: 'Template structure'),
  propertiesTab(ar: 'الخصائص', en: 'Properties'),
  properties(ar: 'خصائص العنصر', en: 'Element properties'),
  templateSettings(ar: 'إعدادات القالب', en: 'Template settings'),
  addField(ar: 'إضافة حقل', en: 'Add field'),
  addText(ar: 'إضافة نص ثابت', en: 'Add static text'),
  addBarcode(ar: 'إضافة باركود', en: 'Add barcode'),
  addImage(ar: 'إضافة صورة', en: 'Add image'),
  twoColumnRow(ar: 'صف بعمودين', en: 'Two-column row'),
  addRow(ar: 'إضافة صف بعمودين', en: 'Add two-column row'),
  element(ar: 'عنصر', en: 'Element'),
  elements(ar: 'العناصر', en: 'Elements'),
  noElements(ar: 'لا توجد عناصر بعد', en: 'No elements yet'),
  selectElement(
    ar: 'اختر عنصراً لتحرير خصائصه',
    en: 'Select an element to edit its properties',
  ),
  moveUp(ar: 'نقل لأعلى', en: 'Move up'),
  moveDown(ar: 'نقل لأسفل', en: 'Move down'),
  duplicateElement(ar: 'تكرار العنصر', en: 'Duplicate element'),
  removeElement(ar: 'حذف العنصر', en: 'Remove element'),
  undo(ar: 'تراجع', en: 'Undo'),
  redo(ar: 'إعادة', en: 'Redo'),
  unsaved(ar: 'تغييرات غير محفوظة', en: 'Unsaved changes'),
  savedState(ar: 'كل التغييرات محفوظة', en: 'All changes saved'),
  discardChanges(ar: 'تجاهل التغييرات؟', en: 'Discard changes?'),
  discardMessage(
    ar: 'ستفقد التعديلات التي لم تحفظها.',
    en: 'Your unsaved edits will be lost.',
  ),
  elementLimit(
    ar: 'وصل القالب إلى الحد الأقصى للعناصر',
    en: 'The template has reached its element limit',
  ),
  editorLoadFailed(
    ar: 'تعذر تحميل القالب من الخادم',
    en: 'Could not load the template from the server',
  ),
  nameRequired(ar: 'اسم القالب مطلوب.', en: 'A template name is required.'),
  invalidTemplate(
    ar: 'راجع إعدادات القالب وعناصره',
    en: 'Review the template settings and elements',
  ),
  builtInReadOnly(
    ar: 'القوالب المدمجة للقراءة فقط؛ انسخ القالب لإنشاء نسخة قابلة للتعديل.',
    en: 'Built-in templates are read-only. Duplicate this template to edit a copy.',
  ),
  previewUnavailable(
    ar: 'المعاينة غير متاحة لهذا المحتوى؛ راجع العناصر أو مفاتيح الصور.',
    en: 'Preview is unavailable for this content. Review elements or image asset keys.',
  ),
  clearBackground(ar: 'إزالة صورة الخلفية', en: 'Clear background image'),
  backgroundAsset(
    ar: 'مفتاح صورة خلفية مستخدم في قالب محمّل',
    en: 'Background asset key referenced by a loaded template',
  ),
  nestedElementNotEditable(
    ar: 'هذا العنصر الفرعي لا يدعم التحرير داخل الصف؛ احذف الصف وأعد إنشاءه بحقول نصية.',
    en: 'This child type cannot be edited inside a row. Remove the row and recreate it with text-field children.',
  ),
  noExistingAssets(
    ar: 'لا توجد مفاتيح صور آمنة مستخدمة في القوالب المحمّلة.',
    en: 'No safe image keys are referenced by loaded templates.',
  ),
  uploadPickTooLarge(
    ar: 'حجم الملف يتجاوز حد الاختيار البالغ 20 ميغابايت.',
    en: 'The file exceeds the 20 MiB selection limit.',
  ),
  uploadTooLarge(
    ar: 'تعذر ضغط الصورة إلى 2 ميغابايت أو أقل.',
    en: 'The image could not be compressed to 2 MiB or less.',
  ),
  uploadUnsupportedFormat(
    ar: 'صيغة الصورة غير مدعومة. الصيغ المدعومة PNG وJPEG وWebP؛ لا يدعم SVG أو HEIC أو GIF.',
    en: 'Unsupported image format. PNG, JPEG and WebP are supported; SVG, HEIC and GIF are not.',
  ),
  uploadDimensions(
    ar: 'تعذر تحجيم أبعاد الصورة إلى الحدود المسموحة.',
    en: 'The image dimensions could not be resized to the permitted limits.',
  ),
  uploadCorrupt(
    ar: 'ملف الصورة تالف أو يتعذر قراءته.',
    en: 'The image file is corrupted or cannot be read.',
  ),
  uploadPermissionDenied(
    ar: 'ليست لديك صلاحية رفع صور القوالب.',
    en: 'You do not have permission to upload template images.',
  ),
  uploadNetworkFailed(
    ar: 'فشل رفع الصورة بسبب مشكلة في الشبكة. تحقق من الاتصال وحاول مجدداً.',
    en: 'The image upload failed due to a network problem. Check your connection and try again.',
  ),
  invalidUpload(
    ar: 'الصورة غير صالحة أو تتجاوز الحد المسموح',
    en: 'Invalid image or image exceeds the permitted limits',
  ),
  uploadFailed(ar: 'تعذر رفع الصورة', en: 'Could not upload image'),
  addDivider(ar: 'إضافة فاصل', en: 'Add divider'),
  addSection(ar: 'إضافة قسم', en: 'Add section'),
  divider(ar: 'فاصل', en: 'Divider'),
  section(ar: 'قسم', en: 'Section'),
  assetKeyUnavailable(
    ar: 'تعذر قراءة الصورة؛ تحقق من المفتاح والاتصال.',
    en: 'The image could not be read; check the key and connection.',
  ),
  assetKeyMissing(
    ar: 'المفتاح الحالي غير متاح ضمن القوالب المحمّلة.',
    en: 'The current key is not available in loaded templates.',
  );

  const PrintTemplateEditorKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'printtemplateeditor.$name';
}
