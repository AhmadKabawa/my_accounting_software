import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductReorderKeys implements AppKey {
  action('سياسة إعادة طلب المنتج', 'Product reorder policy'),
  productDefault('الحد الافتراضي للمنتج', 'Product default'),
  editDefault('تعديل الحد الافتراضي', 'Edit product default'),
  variant('المتغير', 'Variant'),
  effective('الحد الفعلي', 'Effective level'),
  variantOverride('تجاوز خاص بالمتغير', 'Variant override'),
  editOverride('ضبط تجاوز المتغير', 'Set variant override'),
  inherit('إزالة التجاوز والعودة للوراثة', 'Remove override and inherit'),
  removeDefault('إزالة الحد الافتراضي', 'Remove product default'),
  unset('غير مضبوط', 'Not set'),
  mixedUnits(
    'تستخدم المتغيرات النشطة وحدات مختلفة. اضبط حدود كل متغير على حدة.',
    'Active variants use different units. Set levels per variant.',
  ),
  unitMismatch(
    'وحدة المتغير تختلف عن وحدة الحد الافتراضي.',
    'The variant unit differs from the default unit.',
  ),
  viewOnly('حدود هذا المستودع للقراءة فقط.', 'Warehouse levels are read-only.'),
  chooseWarehouse(
    'اختر مستودعاً لعرض حدوده.',
    'Choose a warehouse to see its levels.',
  ),
  unavailable(
    'سياسة إعادة طلب المنتج غير متاحة.',
    'Product reorder policy is unavailable.',
  ),
  applyAll(
    'تطبيق الحد الافتراضي على كل المستودعات المؤهلة',
    'Apply the default to all eligible warehouses',
  ),
  targetScope(
    'المستودعات المشمولة ({count}): {names}',
    'Warehouses affected ({count}): {names}',
  ),
  saveNow(
    'تُحفظ الحدود فوراً عند التأكيد.',
    'Confirm to save the levels immediately.',
  ),
  confirmDefault(
    'حفظ الحد الافتراضي لكل المستودعات المعروضة؟ ستبقى تجاوزات المتغيرات محفوظة.',
    'Save the default for all listed warehouses? Variant overrides will be preserved.',
  ),
  confirmRemove(
    'إزالة الحد من المستودعات المعروضة؟ ستُحتسب الحدود الفعلية مجدداً.',
    'Remove the level from the listed warehouses? Effective levels will be recalculated.',
  ),
  refreshed(
    'أُعيد تحميل السياسة. راجع الحدود الحالية قبل التعديل مجدداً.',
    'Policy refreshed. Review the current levels before editing again.',
  ),
  uncertain(
    'تعذّر تأكيد الحفظ. أعد المحاولة لإرسال الطلب نفسه.',
    'Save could not be confirmed. Retry to send the same request.',
  ),
  receipt(
    'تغيّرت حدود {variants} من المتغيرات في {warehouses} من المستودعات. التجاوزات المحفوظة: {overrides}، المستودعات المستثناة: {skipped}.',
    'Levels changed for {variants} variants in {warehouses} warehouses. Preserved overrides: {overrides}. Skipped warehouses: {skipped}.',
  );

  const ProductReorderKeys(this.ar, this.en);
  @override
  final String ar, en;
  @override
  String get key => 'productReorder.$name';
}
