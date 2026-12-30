import 'package:accounting_software/app/core/localization/translations/app_key.dart';

enum SystemSettingsKeys implements AppKey {
  inheritCap(ar: 'يستخدم السقف العام', en: 'Inherits global cap'),
  ownCap(ar: 'سقف خاص بالفرع', en: 'Branch override'),
  resetCap(ar: 'استخدم السقف العام', en: 'Use global cap'),
  confirmResetCap(
    ar: 'هل تريد إزالة سقف الفرع والعودة إلى السقف العام؟',
    en: 'Remove the branch override and use the global cap?',
  ),
  capRange(ar: 'نسبة الخصم من 0 إلى 100', en: 'Discount percentage (0–100)'),

  title(ar: 'إعدادات النظام', en: 'System settings'),
  overviewGroup(ar: 'إعدادات النظام', en: 'System settings'),
  printingGroup(ar: 'إعدادات الطباعة', en: 'Printing setup'),
  overviewSubtitle(
    ar: 'إدارة إعدادات النظام وإعدادات الطباعة وقوالبها.',
    en: 'Manage system settings, printing settings and templates.',
  ),
  overviewSearch(ar: 'بحث في الإدارة', en: 'Search administration'),
  overviewSearchHint(
    ar: 'ابحث عن قسم أو وظيفة',
    en: 'Search administration areas',
  ),
  overviewNoResults(
    ar: 'لا توجد أقسام مطابقة',
    en: 'No matching administration areas',
  ),
  printingTemplatesDescription(
    ar: 'إدارة قوالب الطباعة وتصميم المستندات والملصقات.',
    en: 'Manage print templates and document or label layouts.',
  ),
  printingSettingsDescription(
    ar: 'إعداد الطابعات ووسائل الاتصال وخيارات الطباعة.',
    en: 'Configure printers, transports and printing options.',
  ),
  description(
    ar: 'إدارة مفاتيح الإعدادات حسب النطاق العام أو الفرع أو المستخدم.',
    en: 'Manage settings keys at global, branch, or user scope.',
  ),
  noSettings(ar: 'لا توجد إعدادات مسجلة', en: 'No settings records found'),
  noOverrides(
    ar: 'لا توجد قيمة مقروءة من الخادم لهذا المفتاح.',
    en: 'No server value was returned for this key.',
  ),
  readOnly(ar: 'قراءة فقط', en: 'Read only'),
  disableRequirement(
    ar: 'إيقاف اشتراط التكلفة',
    en: 'Disable cost requirement',
  ),
  valuesUnverified(ar: 'للعرض فقط حالياً', en: 'View only for now'),
  home(ar: 'الرئيسية', en: 'Home'),
  scope(ar: 'النطاق', en: 'Scope'),
  globalScope(ar: 'عام', en: 'Global'),
  branchScope(ar: 'فرع', en: 'Branch'),
  userScope(ar: 'مستخدم', en: 'User'),
  settingKey(ar: 'المفتاح', en: 'Setting key'),
  settingValue(ar: 'القيمة', en: 'Value'),
  effect(ar: 'الأثر', en: 'Effect'),
  negativeStockPolicy(ar: 'سياسة المخزون السالب', en: 'Negative stock policy'),
  negativeStockPolicyEffect(
    ar: 'يحدد ما يحدث عند البيع دون رصيد متاح.',
    en: 'What happens when selling without available stock.',
  ),
  costMethod(ar: 'طريقة التكلفة', en: 'Cost method'),
  costMethodEffect(
    ar: 'أساس تسعير افتراضي فقط؛ الربح يُحسب من متوسط التكلفة.',
    en: 'Only a default pricing basis; profit uses average cost.',
  ),
  requireCostOnSale(ar: 'اشتراط التكلفة عند البيع', en: 'Require cost on sale'),
  requireCostOnSaleEffect(
    ar: 'تُدار سياسة التكلفة من خطوة الجاهزية في الأرصدة الافتتاحية.',
    en: 'Manage the cost policy in the opening balances readiness step.',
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
    ar: 'لا يمكن التفعيل قبل التحقق من الأرصدة الافتتاحية.',
    en: 'Cannot be enabled until opening balances are verified.',
  ),
  sensitiveChangeTitle(
    ar: 'تأكيد تغيير إعداد حساس',
    en: 'Confirm sensitive setting change',
  ),
  sensitiveChangeMessage(
    ar: 'تغيير اشتراط التكلفة يؤثر في عمليات البيع. هل تريد المتابعة؟',
    en: 'Changing the cost requirement affects sales operations. Continue?',
  ),
  appearanceGroup(ar: 'المظهر واللغة', en: 'Appearance and language'),
  deviceHint(ar: 'يُحفظ على هذا الجهاز.', en: 'Saved on this device.'),
  theme(ar: 'المظهر', en: 'Theme'),
  themeSystem(ar: 'حسب الجهاز', en: 'System'),
  themeLight(ar: 'فاتح', en: 'Light'),
  themeDark(ar: 'داكن', en: 'Dark'),
  language(ar: 'اللغة', en: 'Language'),
  languageArabic(ar: 'العربية', en: 'العربية'),
  languageEnglish(ar: 'English', en: 'English'),
  salesGroup(ar: 'البيع والمخزون', en: 'Sales and stock'),
  accountingGroup(ar: 'المحاسبة والمنطقة', en: 'Accounting and region'),
  valueBlock(ar: 'منع البيع', en: 'Block sales'),
  valueLastCost(ar: 'آخر تكلفة', en: 'Last cost'),
  valueOn(ar: 'مفعّل', en: 'On'),
  valueOff(ar: 'متوقف', en: 'Off'),
  displayPreferences(
    ar: 'عملات العرض والطباعة',
    en: 'Display and print currencies',
  ),
  primaryCurrency(ar: 'عملة العرض الأساسية', en: 'Primary display currency'),
  secondaryCurrency(
    ar: 'عملة العرض الثانوية',
    en: 'Secondary display currency',
  ),
  displayMode(ar: 'طريقة العرض', en: 'Display mode'),
  primaryOnly(ar: 'العملة الأساسية فقط', en: 'Primary only'),
  primaryTooltip(ar: 'الأساسية مع فقاعة', en: 'Primary with tooltip'),
  bothCurrencies(ar: 'العملتان', en: 'Both currencies'),
  printMode(ar: 'طريقة الطباعة', en: 'Print mode'),
  singleCurrency(ar: 'عملة واحدة', en: 'Single currency'),
  swapCurrencies(ar: 'تبديل العملتين', en: 'Swap currencies'),
  switchDisplayCurrency(
    ar: 'عرض مؤقت بعملة {currency}',
    en: 'Temporarily display in {currency}',
  ),
  fxSidePolicy(ar: 'سياسة جهات سعر الصرف', en: 'FX side policy'),
  fxSideImpact(
    ar: 'يسري تغيير الجهة على العمليات الجديدة فقط.',
    en: 'Side changes apply to new operations only.',
  ),
  salePricing(ar: 'تسعير البيع', en: 'Sale pricing'),
  localPriceInUsd(ar: 'السعر المحلي بالدولار', en: 'Local price in USD'),
  receiptUsd(ar: 'قبض الدولار', en: 'USD receipt'),
  receiptLocal(ar: 'قبض العملة المحلية', en: 'Local receipt'),
  paymentLocal(ar: 'دفع العملة المحلية', en: 'Local payment'),
  paymentUsd(ar: 'دفع الدولار', en: 'USD payment'),
  expenseSalary(ar: 'مصروف الراتب', en: 'Salary expense'),
  costPurchase(ar: 'تكلفة الشراء', en: 'Purchase cost'),
  bookValuation(ar: 'التقييم الدفتري', en: 'Book valuation'),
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
