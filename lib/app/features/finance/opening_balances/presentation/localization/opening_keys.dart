import 'package:accounting_software/app/core/localization/translations/app_key.dart';

import '../../domain/opening_models.dart';

enum OpeningKeys implements AppKey {
  title('الأرصدة الافتتاحية', 'Opening balances'),
  description(
    'مراجعة أرصدة المخزون والنقد والأطراف والجاهزية.',
    'Review opening stock, cash, parties, and readiness.',
  ),
  stock('المخزون', 'Stock'),
  cash('الصناديق والبنوك', 'Cash and banks'),
  customers('الزبائن', 'Customers'),
  suppliers('الموردون', 'Suppliers'),
  readiness('الجاهزية', 'Readiness'),
  warehouse('المستودع', 'Warehouse'),
  account('الحساب المالي', 'Financial account'),
  customer('الزبون', 'Customer'),
  supplier('المورد', 'Supplier'),
  product('المنتج', 'Product'),
  currency('العملة', 'Currency'),
  accountCurrency('عملة الحساب · {currency}', 'Account currency · {currency}'),
  date('تاريخ الافتتاح', 'Opening date'),
  amount('المبلغ', 'Amount'),
  notes('ملاحظات', 'Notes'),
  kind('نوع الرصيد', 'Balance type'),
  receivable('ذمة مدينة', 'Customer receivable'),
  customerAdvance('دفعة مقدمة من زبون', 'Customer advance'),
  payable('ذمة دائنة', 'Supplier payable'),
  supplierAdvance('دفعة مقدمة لمورد', 'Supplier advance'),
  quantity('الكمية', 'Quantity'),
  cost('تكلفة الوحدة', 'Unit cost'),
  noColor('دون لون', 'No color'),
  noSize('دون مقاس', 'No size'),
  fillAmount('كمية التعبئة', 'Fill quantity'),
  fill('املأ الكميات الفارغة', 'Fill empty quantities'),
  back('السابق', 'Back'),
  next('التالي', 'Next'),
  finish('إنهاء المراجعة', 'Finish review'),
  clear('مسح مدخلات الخطوة', 'Clear step inputs'),
  preview('معاينة', 'Preview'),
  post('ترحيل الرصيد', 'Post opening balance'),
  blocked(
    'الترحيل محجوب حتى يُتحقق من حماية الخادم من التكرار.',
    'Posting is locked until server-side duplicate protection is verified.',
  ),
  noPermission(
    'هذه الخطوة غير متاحة بصلاحياتك الحالية. يمكنك المتابعة.',
    'Your permissions do not allow this step. You can continue.',
  ),
  emptyTargets(
    'لا توجد سجلات مؤهلة ومتاحة في هذا النطاق.',
    'No eligible records are visible in this scope.',
  ),
  emptyVariants(
    'لا توجد متغيرات فعّالة لهذا المنتج.',
    'This product has no active variants.',
  ),
  targetError('اختر هدفاً متاحاً للتشغيل.', 'Select a target you can operate.'),
  requiredField('هذا الحقل مطلوب.', 'This field is required.'),
  positive(
    'أدخل قيمة موجبة ضمن الدقة المسموحة.',
    'Enter a positive value within the permitted precision.',
  ),
  invalidStock(
    'حدد عملة وكمية وتكلفة موجبتين لكل بند مخزون مدخل.',
    'Select a currency and enter a positive quantity and cost for each stock line.',
  ),
  stockSummary(
    'رصيد {count} متغير في {target} بتاريخ {date}. القيمة حسب العملة · {totals}.',
    'Opening stock for {count} variants in {target} on {date}. Value by currency · {totals}.',
  ),
  stockLine(
    '{variant} · الكمية {quantity} · تكلفة الوحدة {cost}',
    '{variant} · Qty {quantity} · Unit cost {cost}',
  ),
  cashSummary(
    'إيداع افتتاحي بقيمة {amount} في {target} بتاريخ {date}.',
    'Opening deposit of {amount} in {target} on {date}.',
  ),
  partySummary(
    '{target} · {kind} · {amount} بتاريخ {date}.',
    '{target} · {kind} · {amount} on {date}.',
  ),
  impact(
    'يُسجّل الافتتاح مرة واحدة ويقابله قيد في حساب الأرصدة الافتتاحية. التصحيح عبر التسوية.',
    'An opening posts once against Opening Balance Equity. Use an adjustment to correct it.',
  ),
  posted('تم ترحيل الرصيد الافتتاحي.', 'The opening balance was posted.'),
  rejected(
    'رفض الخادم الطلب. راجع المدخلات والفترة والصلاحيات.',
    'The server rejected the request. Check the inputs, period and permissions.',
  ),
  duplicate(
    'يوجد افتتاحي لأحد المفاتيح المحددة. صححه بالتسوية.',
    'An opening already exists for a selected key. Use an adjustment.',
  ),
  unknown(
    'نتيجة الترحيل غير مؤكدة. تحقّق من الأثر قبل المتابعة.',
    'The posting outcome is unknown. Check the evidence before continuing.',
  ),
  partial(
    'عُثر على أثر لبعض البنود. راجع المصدر قبل المتابعة.',
    'Evidence exists for only some lines. Review the source before continuing.',
  ),
  found(
    'عُثر على أرصدة افتتاحية للمفاتيح المحددة. التصحيح عبر التسوية.',
    'Opening balances exist for these keys. Use an adjustment to correct them.',
  ),
  check('تحقق من الأثر', 'Check posting evidence'),
  stockAdjustment('تسوية الجرد', 'Stock adjustment'),
  partyAdjustment('تسوية رصيد الطرف', 'Party balance adjustment'),
  cashCorrection(
    'راجع المحاسب لتسوية الحساب وفق الإجراء المعتمد.',
    'Ask the accountant to correct the account through the approved adjustment flow.',
  ),
  branchReview('مراجعة الفرع المحدد', 'Review selected branch'),
  missing('نواقص الجاهزية', 'Readiness gaps'),
  ready('جاهز', 'Ready'),
  notReady('غير جاهز', 'Not ready'),
  costsChecked(
    'راجعت تكلفة المنتجات القابلة للبيع',
    'I reviewed sellable product costs',
  ),
  reconciled(
    'طابقت أرصدة الحسابات والأطراف',
    'I reconciled accounts and parties',
  ),
  zeros('اعتمدت الأرصدة الصفرية', 'I approved zero balances'),
  evidenceReference(
    'مرجع الإثبات (1–500 حرف)',
    'Evidence reference (1–500 characters)',
  ),
  approve('اعتماد الافتتاح', 'Approve opening'),
  enableCost('اشتراط تكلفة للبيع', 'Require cost for sales'),
  disableCost('إلغاء اشتراط التكلفة', 'Remove cost requirement'),
  enableImpact(
    'سيُمنع البيع دون تكلفة في هذا النطاق.',
    'Sales without a cost will be blocked in this scope.',
  ),
  disableImpact(
    'سيسمح هذا الإعداد بالبيع دون تكلفة في هذا النطاق.',
    'This setting will allow sales without a cost in this scope.',
  ),
  reviewAgain(
    'تعذّر تأكيد الإجراء. راجع الجاهزية مجدداً قبل المتابعة.',
    'Action unconfirmed. Review readiness again before continuing.',
  ),
  recorded('تم حفظ التغيير', 'Change saved'),
  global('المؤشرات تشمل جميع الفروع.', 'These figures cover all branches.'),
  refresh('تحديث الجاهزية', 'Refresh readiness'),
  readAt('آخر قراءة · {time}', 'Last read · {time}'),
  variantsTotal('إجمالي المتغيرات', 'Total variants'),
  withoutCost('متغيرات دون سجل تكلفة', 'Variants without a cost record'),
  stockedWithoutCost(
    'متغيرات بمخزون موجب دون سجل تكلفة',
    'Variants with positive stock and no cost record',
  ),
  accountsWithoutOpening(
    'حسابات فعّالة دون افتتاحي',
    'Active accounts without an opening',
  ),
  stockMovements('حركات المخزون الافتتاحية', 'Opening stock movements'),
  policyOn(
    'منع البيع بلا تكلفة مفعّل في هذا النطاق.',
    'This scope blocks sales without a cost.',
  ),
  policyOff(
    'منع البيع بلا تكلفة غير مفعّل في هذا النطاق.',
    'This scope currently allows sales without a cost.',
  ),
  readinessUnavailable(
    'تعذّر التحقق من الجاهزية.',
    'Readiness could not be verified.',
  ),
  readinessBlocked(
    'استكمل تكلفة المتغيرات ذات المخزون الموجب.',
    'Complete the cost records for variants with positive stock.',
  ),
  readinessReview(
    'راجع تكلفة القابل للبيع وطابق أرصدة الحسابات والأطراف مع كشف الافتتاح، بما فيها الحسابات الصفرية.',
    'Review sellable variant costs and reconcile account and party balances against the opening schedule, including zero balances.',
  ),
  settingsReview('مراجعة الإعدادات', 'Review system settings'),
  activationLocked(
    'يتطلب التفعيل تحققاً خادمياً عند الحفظ.',
    'Activation requires a server-side check at save time.',
  );

  const OpeningKeys(this.ar, this.en);
  @override
  final String ar, en;
  @override
  String get key => 'openingBalances.$name';

  static OpeningKeys step(OpeningStep value) => switch (value) {
    OpeningStep.stock => stock,
    OpeningStep.cash => cash,
    OpeningStep.customers => customers,
    OpeningStep.suppliers => suppliers,
    OpeningStep.readiness => readiness,
  };

  static OpeningKeys balanceKind(OpeningKind value) => switch (value) {
    OpeningKind.customerReceivable => receivable,
    OpeningKind.customerAdvance => customerAdvance,
    OpeningKind.supplierPayable => payable,
    OpeningKind.supplierAdvance => supplierAdvance,
  };
}
