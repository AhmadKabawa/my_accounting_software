import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum PricingRulesKeys implements AppKey {
  title(ar: 'قواعد التسعير', en: 'Pricing rules'),
  ruleName(ar: 'الاسم', en: 'Name'),
  code(ar: 'الكود', en: 'Code'),
  priority(ar: 'الأولوية', en: 'Priority'),
  priorityNumber(ar: 'الأولوية: {value}', en: 'Priority: {value}'),
  notes(ar: 'ملاحظات', en: 'Notes'),
  lists(ar: 'القوائم المشمولة', en: 'Included price lists'),
  targets(ar: 'الهدف', en: 'Target'),
  status(ar: 'الحالة', en: 'Status'),
  validity(ar: 'الصلاحية', en: 'Validity'),
  forced(ar: 'إلزامية', en: 'Forced'),
  add(ar: 'إضافة قاعدة', en: 'Add rule'),
  searchRules(ar: 'ابحث عن قاعدة موجودة', en: 'Search existing rules'),
  apply(ar: 'تطبيق على المنتج', en: 'Apply to product'),
  completeMissing(ar: 'إكمال البيانات الناقصة', en: 'Complete missing details'),
  edit(ar: 'تعديل القاعدة', en: 'Edit rule'),
  duplicate(ar: 'تكرار القاعدة', en: 'Duplicate rule'),
  save(ar: 'حفظ', en: 'Save'),
  cancel(ar: 'إلغاء', en: 'Cancel'),
  draft(ar: 'مسودة', en: 'Draft'),
  active(ar: 'فعّال', en: 'Active'),
  disabled(ar: 'معطّل', en: 'Disabled'),
  system(ar: 'قاعدة نظام مقفلة', en: 'Locked system rule'),
  readOnly(ar: 'قاعدة النظام للقراءة فقط', en: 'System rules are read-only'),
  empty(ar: 'لا توجد قواعد تسعير', en: 'No pricing rules'),
  emptyDescription(
    ar: 'أضف قاعدة لتحديد طريقة احتساب الأسعار للمنتج.',
    en: 'Add a rule to define how this product price is calculated.',
  ),
  loadFailed(
    ar: 'تعذر تحميل قواعد التسعير',
    en: 'Could not load pricing rules',
  ),
  nameRequired(ar: 'اسم القاعدة مطلوب', en: 'Rule name is required'),
  lineRequired(
    ar: 'أضف قائمة أسعار واحدة على الأقل',
    en: 'Add at least one price-list line',
  ),
  duplicatePriceList(
    ar: 'لا يمكن تكرار قائمة الأسعار في القاعدة نفسها',
    en: 'A price list can appear only once in a rule',
  ),
  targetRequired(
    ar: 'أضف هدفاً واحداً على الأقل أو أكد أنها قاعدة عامة',
    en: 'Add a target or confirm this is a global rule',
  ),
  percentageInvalid(
    ar: 'النسبة يجب أن تكون بين 0 و1000',
    en: 'Percentage must be between 0 and 1000',
  ),
  dateInvalid(
    ar: 'تاريخ النهاية يجب أن يأتي بعد تاريخ البداية',
    en: 'End date must be after start date',
  ),
  deleteTitle(ar: 'حذف قاعدة التسعير؟', en: 'Delete pricing rule?'),
  deleteConfirm(
    ar: 'لا يمكن التراجع عن حذف القاعدة.',
    en: 'This rule cannot be restored after deletion.',
  ),
  confirm(ar: 'تأكيد', en: 'Confirm'),
  delete(ar: 'حذف', en: 'Delete'),
  applicableOnly(
    ar: 'القواعد المنطبقة على هذا المنتج',
    en: 'Rules applicable to this product',
  ),
  inherited(ar: 'موروثة', en: 'Inherited'),
  generalRule(ar: 'قاعدة عامة', en: 'General rule'),
  applies(ar: 'منطبقة', en: 'Applicable'),
  allRules(ar: 'كل القواعد', en: 'All rules'),
  newRule(ar: 'قاعدة جديدة', en: 'New rule'),
  openRule(ar: 'فتح القاعدة', en: 'Open rule'),
  confirmLink(ar: 'تأكيد ربط القاعدة', en: 'Confirm rule link'),
  sharedRuleImpact(
    ar: 'هذه القاعدة مشتركة مع {count} من الأهداف الأخرى. تعديلها يؤثر في جميع هذه الأهداف.',
    en: 'This rule is shared with {count} other targets. Editing it affects all of them.',
  ),
  openRulesScreen(ar: 'إدارة قواعد التسعير', en: 'Manage pricing rules'),
  priorityMandatory(ar: 'إلزامي', en: 'Mandatory'),
  general(ar: 'كل المنتجات', en: 'All products'),
  unknownList(ar: 'قائمة {id}', en: 'List {id}'),
  unknownTarget(ar: 'هدف {type}: {id}', en: '{type} target: {id}'),
  noDates(ar: 'دائماً', en: 'Always'),
  notAvailable(ar: '\u2014', en: '\u2014'),
  percent(ar: '{value}%', en: '{value}%'),
  percentage(ar: 'النسبة %', en: 'Percentage %'),
  listChip(ar: '{name} · {percentage}%', en: '{name} · {percentage}%'),
  allLists(ar: 'كل القوائم', en: 'All price lists'),
  removeList(ar: 'إزالة القائمة', en: 'Remove list'),
  calculationMethod(ar: 'طريقة الحساب', en: 'Calculation method'),
  costBasis(ar: 'أساس التكلفة', en: 'Cost basis'),
  rounding(ar: 'مقدار التقريب', en: 'Rounding increment'),
  targetType(ar: 'نوع الهدف', en: 'Target type'),
  addTarget(ar: 'إضافة هدف', en: 'Add target'),
  removeTarget(ar: 'إزالة الهدف', en: 'Remove target'),
  targetName(ar: 'اسم الهدف', en: 'Target name'),
  productTarget(ar: 'منتج', en: 'Product'),
  categoryTarget(ar: 'فئة', en: 'Category'),
  productTypeTarget(ar: 'نوع منتج', en: 'Product type'),
  brandTarget(ar: 'ماركة', en: 'Brand'),
  tagTarget(ar: 'وسم', en: 'Tag'),
  validFrom(ar: 'صالحة من', en: 'Valid from'),
  validTo(ar: 'صالحة إلى', en: 'Valid to'),
  line(ar: 'سطر قائمة الأسعار', en: 'Price-list line'),
  methodMarkup(ar: 'زيادة على التكلفة', en: 'Markup'),
  methodMargin(ar: 'هامش ربح', en: 'Margin'),
  costLast(ar: 'آخر شراء', en: 'Last purchase'),
  costAverage(ar: 'متوسط التكلفة', en: 'Average cost'),
  noTargets(ar: 'بلا أهداف (عامة)', en: 'No targets (global)'),
  globalConfirm(
    ar: 'تأكيد تطبيق القاعدة على كل المنتجات',
    en: 'Confirm applying this rule to all products',
  ),
  globalConfirmTitle(
    ar: 'تأكيد القاعدة العامة',
    en: 'Confirm global pricing rule',
  ),
  globalConfirmMessage(
    ar: 'ستطبق هذه القاعدة على جميع المنتجات. هل تريد المتابعة؟',
    en: 'This rule will apply to every product. Do you want to continue?',
  ),
  copySuffix(ar: ' (نسخة)', en: ' (Copy)');

  const PricingRulesKeys({required this.ar, required this.en});
  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'catalog.pricingRules.$name';
}
