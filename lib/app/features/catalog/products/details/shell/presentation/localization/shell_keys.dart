import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductDetailsShellKeys implements AppKey {
  pageTitle(ar: 'تفاصيل المنتج', en: 'Product details'),
  catalogLabel(ar: 'الكتالوج', en: 'Catalog'),
  productsLabel(ar: 'المنتجات', en: 'Products'),
  productNumber(ar: 'رقم المنتج:', en: 'Product ID:'),
  identityStage(ar: 'الهوية', en: 'Identity'),
  configurationStage(ar: 'الإعداد', en: 'Configuration'),
  salesUnitsStage(ar: 'وحدات البيع', en: 'Sales units'),
  visualContentStage(ar: 'المحتوى المرئي', en: 'Visual content'),
  reviewStage(ar: 'المراجعة', en: 'Review'),
  identityGroup(ar: 'الهوية', en: 'Identity'),
  classificationGroup(ar: 'التصنيف والوصف', en: 'Classification'),
  advancedGroup(ar: 'إعدادات متقدمة', en: 'Advanced settings'),
  saveWithDefinition(ar: 'يُحفظ مع تعريف المنتج', en: 'Saved with product definition'),
  previewPending(ar: 'ستظهر المعاينة هنا عند تنفيذ مرحلة المعاينة.', en: 'The preview will appear here when the preview stage is implemented.');

  const ProductDetailsShellKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'cat02.shell.$name';

  static const stageKeys = [
    identityStage,
    configurationStage,
    salesUnitsStage,
    visualContentStage,
    reviewStage,
  ];
}
