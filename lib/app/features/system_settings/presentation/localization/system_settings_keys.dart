import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum SystemSettingsKeys implements AppKey {
  title(ar: 'إعدادات النظام', en: 'System settings'),
  overviewGroup(ar: 'إعدادات النظام', en: 'System settings'),
  printingGroup(ar: 'إعدادات الطباعة', en: 'Printing setup'),
  overviewSubtitle(ar: 'إدارة إعدادات النظام وإعدادات الطباعة وقوالبها.', en: 'Manage system settings, printing settings and templates.'),
  overviewSearch(ar: 'بحث في الإدارة', en: 'Search administration'),
  overviewSearchHint(ar: 'ابحث عن قسم أو وظيفة', en: 'Search administration areas'),
  overviewNoResults(ar: 'لا توجد أقسام مطابقة', en: 'No matching administration areas'),
  printingTemplatesDescription(ar: 'إدارة قوالب الطباعة وتصميم المستندات والملصقات.', en: 'Manage print templates and document or label layouts.'),
  printingSettingsDescription(ar: 'إعداد الطابعات ووسائل الاتصال وخيارات الطباعة.', en: 'Configure printers, transports and printing options.'),
  description(
    ar: 'إدارة مفاتيح الإعدادات حسب النطاق العام أو الفرع أو المستخدم.',
    en: 'Manage settings keys at global, branch, or user scope.',
  ),
  noSettings(ar: 'لا توجد إعدادات مسجلة', en: 'No settings records found'),
  noOverrides(ar: 'لا توجد قيمة مقروءة من الخادم لهذا المفتاح.',
      en: 'No server value was returned for this key.'),
  readOnly(ar: 'قراءة فقط', en: 'Read only'),
  disableRequirement(ar: 'إيقاف اشتراط التكلفة',
      en: 'Disable cost requirement'),
  valuesUnverified(ar: 'بانتظار Backend (B-74): القيم البديلة غير موثقة.',
      en: 'Awaiting Backend (B-74): alternative values are not documented.'),
  home(ar: 'الرئيسية', en: 'Home'),
  scope(ar: 'النطاق', en: 'Scope'),
  globalScope(ar: 'عام', en: 'Global'),
  branchScope(ar: 'فرع', en: 'Branch'),
  userScope(ar: 'مستخدم', en: 'User'),
  settingKey(ar: 'المفتاح', en: 'Setting key'),
  settingValue(ar: 'القيمة', en: 'Value'),
  effect(ar: 'الأثر', en: 'Effect'),
  negativeStockPolicy(
    ar: 'سياسة المخزون السالب',
    en: 'Negative stock policy',
  ),
  negativeStockPolicyEffect(
    ar: 'BLOCK يمنع البيع دون رصيد متاح.',
    en: 'BLOCK prevents sales without available stock.',
  ),
  costMethod(ar: 'طريقة التكلفة', en: 'Cost method'),
  costMethodEffect(
    ar: 'LAST أساس تسعير افتراضي فقط؛ الربح يُحسب من المتوسط.',
    en: 'LAST is only a default pricing basis; profit uses average cost.',
  ),
  requireCostOnSale(
    ar: 'اشتراط التكلفة عند البيع',
    en: 'Require cost on sale',
  ),
  requireCostOnSaleEffect(
    ar: 'لا يمكن تفعيل هذا الشرط قبل اكتمال الأرصدة الافتتاحية.',
    en: 'This requirement cannot be enabled before opening balances are complete.',
  ),
  discountMaxPercent(ar: 'حد الخصم', en: 'Discount cap'),
  discountMaxPercentEffect(
    ar: 'يُدار من مسار سقف الخصم، وليس من محرر الإعدادات.',
    en: 'Managed by the discount-cap flow, not the settings editor.',
  ),
  timezone(ar: 'المنطقة الزمنية', en: 'Timezone'),
  timezoneEffect(
    ar: 'تؤثر في تاريخ القيد قرب منتصف الليل.',
    en: 'Affects accounting dates around midnight.',
  ),
  readinessUnverified(
    ar: 'بانتظار Backend (B-74): تعذر التحقق من جاهزية الأرصدة الافتتاحية.',
    en: 'Awaiting Backend (B-74): opening readiness could not be verified.',
  ),
  sensitiveChangeTitle(
    ar: 'تأكيد تغيير إعداد حساس',
    en: 'Confirm sensitive setting change',
  ),
  sensitiveChangeMessage(
    ar: 'تغيير اشتراط التكلفة يؤثر في عمليات البيع. هل تريد المتابعة؟',
    en: 'Changing the cost requirement affects sales operations. Continue?',
  ),
  save(ar: 'حفظ', en: 'Save'),
  cancel(ar: 'إلغاء', en: 'Cancel'),
  retry(ar: 'إعادة المحاولة', en: 'Retry');

  const SystemSettingsKeys({required this.ar, required this.en});

  @override
  final String ar;
  @override
  final String en;
  @override
  String get key => 'systemsettings.$name';
}
