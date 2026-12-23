import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum ProductCostKeys implements AppKey {
  warning(
    ar: 'يعيد تقييم المخزون ويرحّل قيداً محاسبياً',
    en: 'Revalues inventory and posts an accounting entry',
  ),
  uniform(ar: 'موحّدة', en: 'Uniform'),
  mixed(ar: 'تكاليف مختلفة', en: 'Different costs'),
  unknown(ar: 'لا توجد تكلفة مؤكدة بعد', en: 'No confirmed cost yet'),
  amount(ar: 'مبلغ التكلفة', en: 'Cost amount'),
  currency(ar: 'العملة', en: 'Currency'),
  reason(
    ar: 'السبب (إلزامي، حتى 500 حرف)',
    en: 'Reason (required, up to 500 characters)',
  ),
  preview(ar: 'معاينة الأثر', en: 'Preview impact'),
  previewBaseOnly(
    ar: 'التنفيذ بهذه العملة متوقف حتى تتوفر معاينة الأثر من الخادم. اختر العملة الأساسية.',
    en: 'Changes in this currency are paused until the server can preview the impact. Choose the base currency.',
  ),
  previewFailed(
    ar: 'تعذرت معاينة الأثر؛ راجع المدخلات قبل التنفيذ',
    en: 'Impact preview unavailable; review inputs before execution',
  ),
  unavailable(
    ar: 'تعديل الدفعة غير متاح حتى اعتماد عقد التكلفة',
    en: 'Batch editing is unavailable until the cost contract is verified',
  ),
  maxTargets(ar: 'اختر 500 متغير أو أقل', en: 'Select 500 variants or fewer'),
  result(
    ar: '{qty} كمية · {old} ← {new} · فرق التقييم {delta}',
    en: 'Qty {qty} · {old} → {new} · valuation delta {delta}',
  ),
  apply(ar: 'تغيير التكلفة', en: 'Change cost'),
  done(ar: 'تم تغيير التكلفة', en: 'Cost changed'),
  confirmTitle(ar: 'تأكيد تغيير التكلفة', en: 'Confirm cost change'),
  confirmBody(
    ar: 'سيعاد تقييم المخزون ويُرحّل قيد محاسبي. عدد المتغيرات: {count}.',
    en: 'Inventory is revalued and a journal entry is posted. Variants: {count}.',
  );

  const ProductCostKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'catalog.productCost.$name';
}
