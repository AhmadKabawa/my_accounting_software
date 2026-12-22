import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum PrintTemplateEditorPropertyKeys implements AppKey {
  dividerThickness(ar: 'سماكة الفاصل', en: 'Divider thickness'),
  sectionTitle(ar: 'عنوان القسم', en: 'Section title'),
  code128(ar: 'Code 128', en: 'Code 128'),
  code39(ar: 'Code 39', en: 'Code 39'),
  ean13(ar: 'EAN-13', en: 'EAN-13'),
  ean8(ar: 'EAN-8', en: 'EAN-8'),
  upcA(ar: 'UPC-A', en: 'UPC-A'),
  upcE(ar: 'UPC-E', en: 'UPC-E'),
  itf14(ar: 'ITF-14', en: 'ITF-14'),
  field(ar: 'الحقل الديناميكي', en: 'Data field'),
  staticText(ar: 'النص الثابت', en: 'Static text'),
  barcode(ar: 'الباركود', en: 'Barcode'),
  image(ar: 'الصورة', en: 'Image'),
  caption(ar: 'عنوان الحقل', en: 'Field caption'),
  leftRatio(ar: 'نسبة العمود الأيسر', en: 'Left column ratio'),
  rightRatio(ar: 'نسبة العمود الأيمن', en: 'Right column ratio'),
  fontSize(ar: 'حجم الخط (pt)', en: 'Font size (pt)'),
  alignment(ar: 'المحاذاة', en: 'Alignment'),
  start(ar: 'بداية', en: 'Start'),
  center(ar: 'وسط', en: 'Center'),
  end(ar: 'نهاية', en: 'End'),
  bold(ar: 'عريض', en: 'Bold'),
  visible(ar: 'ظاهر', en: 'Visible'),
  showValue(ar: 'إظهار قيمة الباركود', en: 'Show barcode value'),
  symbology(ar: 'نوع الباركود', en: 'Barcode symbology'),
  assetKey(
    ar: 'مفتاح صورة مستخدم في قالب محمّل',
    en: 'Image asset key referenced by a loaded template',
  ),
  imageWidth(ar: 'عرض الصورة (مم)', en: 'Image width (mm)'),
  imageHeight(ar: 'ارتفاع الصورة (مم)', en: 'Image height (mm)'),
  uploadAsset(ar: 'رفع صورة', en: 'Upload image'),
  imageFit(ar: 'ملاءمة الصورة', en: 'Image fit'),
  contain(ar: 'احتواء', en: 'Contain'),
  cover(ar: 'تغطية', en: 'Cover'),
  fill(ar: 'ملء', en: 'Fill'),
  width(ar: 'العرض (مم)', en: 'Width (mm)'),
  height(ar: 'الارتفاع (مم)', en: 'Height (mm)'),
  margins(ar: 'الهوامش (مم)', en: 'Margins (mm)'),
  top(ar: 'أعلى', en: 'Top'),
  right(ar: 'يمين', en: 'Right'),
  bottom(ar: 'أسفل', en: 'Bottom'),
  left(ar: 'يسار', en: 'Left'),
  sheetLayout(ar: 'تخطيط الورقة', en: 'Sheet layout'),
  columns(ar: 'الأعمدة', en: 'Columns'),
  rows(ar: 'الصفوف', en: 'Rows'),
  cellWidth(ar: 'عرض الخلية (مم)', en: 'Cell width (mm)'),
  cellHeight(ar: 'ارتفاع الخلية (مم)', en: 'Cell height (mm)'),
  gapX(ar: 'الفاصل الأفقي (مم)', en: 'Horizontal gap (mm)'),
  gapY(ar: 'الفاصل العمودي (مم)', en: 'Vertical gap (mm)');

  const PrintTemplateEditorPropertyKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'printtemplateeditorproperty.$name';
}
