import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import '../domain/reorder_query.dart';

enum ReorderKeys implements AppKey {
  title(ar:'مستويات إعادة الطلب',en:'Reorder levels'),
  editLevels(ar:'تعديل الحدود',en:'Edit reorder levels'),
  warehouse(ar:'المستودع',en:'Warehouse'),
  warehouseLevelScope(ar:'الحد لهذا المستودع',en:'Level for this warehouse'),
  productLevelScope(ar:'حدود المنتج المحدد',en:'Levels for the selected product'),
  search(ar:'المنتج أو SKU أو الباركود',en:'Product, SKU or barcode'),
  product(ar:'المنتج / اللون / المقاس',en:'Product / color / size'),
  sku(ar:'SKU',en:'SKU'),
  onHand(ar:'بالمخزن',en:'On hand'),
  reserved(ar:'المحجوز',en:'Reserved'),
  available(ar:'المتاح',en:'Available'),
  incoming(ar:'القادم',en:'Incoming'),
  minimum(ar:'الحد الأدنى',en:'Minimum'),
  reorder(ar:'كمية الطلب',en:'Reorder quantity'),
  shortage(ar:'مقدار النقص',en:'Shortage'),
  configured(ar:'لها حد',en:'With level'),
  low(ar:'تحت الحد',en:'Below minimum'),
  exhausted(ar:'نافدة',en:'Out of stock'),
  missing(ar:'بلا حد',en:'No level'),
  sufficient(ar:'كافٍ',en:'Sufficient'),
  category(ar:'التصنيف',en:'Category'),
  color(ar:'اللون',en:'Color'),
  size(ar:'المقاس',en:'Size'),
  status(ar:'الحالة',en:'Status'),
  dirty(ar:'تعديلات معلّقة',en:'Pending changes'),
  changed(ar:'معدّل',en:'Modified'),
  invalid(ar:'أدخل كمية غير سالبة حتى أربع منازل عشرية؛ الحد مطلوب ما دامت كمية الطلب موجودة.',en:'Enter a nonnegative quantity with up to four decimal places; minimum is required when reorder quantity is set.'),
  discard(ar:'تراجع',en:'Discard'),
  discardMessage(ar:'سيتم فقد التعديلات غير المحفوظة. هل تريد المتابعة؟',en:'Unsaved changes will be lost. Continue?'),
  confirmDelete(ar:'سيتم حذف {count} من سجلات الحدود التي أفرغت حقليها. هل تريد الحفظ؟',en:'Remove {count} level records with both fields cleared and save?'),
  saved(ar:'حُفظت الحدود',en:'Reorder levels saved'),
  partial(ar:'حُفظ جزء من التعديلات. بقيت التعديلات غير المحفوظة للمراجعة والمحاولة مجدداً.',en:'Some changes were saved. Unsaved changes remain for review and retry.'),
  fill(ar:'تعبئة جماعية',en:'Bulk fill'),
  stage(ar:'تطبيق على التعديلات',en:'Stage changes'),
  copy(ar:'نسخ من مستودع',en:'Copy from warehouse'),
  source(ar:'المستودع المصدر',en:'Source warehouse'),
  missingOnly(ar:'المفقود فقط',en:'Missing only'),
  replace(ar:'استبدال',en:'Replace'),
  mode(ar:'طريقة النسخ',en:'Copy mode'),
  preview(ar:'معاينة النسخ',en:'Copy preview'),
  copyCounts(ar:'إضافات: {add}، تعديلات: {update}. لن تُحفظ حتى تضغط حفظ.',en:'Additions: {add}, updates: {update}. Nothing is written until Save.'),
  additions(ar:'إضافات',en:'Additions'),
  updates(ar:'تعديلات',en:'Updates'),
  saveFirst(ar:'احفظ أو تراجع عن التعديلات أولاً.',en:'Save or discard pending changes first.'),
  createPurchase(ar:'إنشاء مسودة شراء',en:'Create purchase draft'),
  proposalEmpty(ar:'لا توجد أسطر محددة بكمية طلب موجبة.',en:'No selected rows have a positive proposed quantity.'),
  proposalAccess(ar:'لا يمكن إنشاء فاتورة شراء لهذا المستودع بصلاحياتك الحالية.',en:'Your current access does not permit a purchase invoice for this warehouse.'),
  noWarehouse(ar:'لا يوجد مستودع متاح',en:'No accessible warehouse'),
  empty(ar:'لا توجد متغيرات',en:'No variants'),
  noResults(ar:'لا توجد نتائج',en:'No matching variants'),
  clearFilters(ar:'غيّر عوامل التصفية أو البحث.',en:'Change the filters or search.'),
  readOnly(ar:'التحرير على الويب أو سطح المكتب فقط.',en:'Editing is available on desktop or web.'),
  ;
  const ReorderKeys({required this.ar,required this.en});
  @override
  final String ar,en;
  @override
  String get key=>'reorderLevels.$name';
  static ReorderKeys statusKey(ReorderStatus status)=>switch(status){
    ReorderStatus.configured=>configured,ReorderStatus.low=>low,ReorderStatus.exhausted=>exhausted,
    ReorderStatus.missing=>missing,ReorderStatus.sufficient=>sufficient,
  };
}
