# التدقيق الشامل لوحدة المالية — UI/Core وClean Architecture

- **تاريخ التدقيق:** 2026-12-28
- **المستودع:** `AhmadKabawa/my_accounting_software`
- **فرع التقرير:** `docs/audit-pricing-parties-2026-12-27`
- **مرجع الكود:** `main` — `56f4de0e3380e323e059684b2817c32b7b24a958`
- **الفرع قبل هذا التقرير:** يتضمن تقارير Pricing/Parties وPurchasing/Organization وتقارير تدقيق أخرى؛ أُضيف هذا الملف دون تغيير تلك الملفات.
- **طبيعة العمل:** فحص ساكن للمصدر، سجل الشاشات، Briefs، قواعد المعمارية، الاختبارات، ووثائق Backend المتاحة.

> هذا التقرير لا يعني تشغيل Flutter Analyze أو اختبارات Flutter أو CI. لم أشغّل التطبيق، ولم أختبر REST/RPC/RLS أو قاعدة Supabase مباشرة. لا أستنتج نجاح العمليات المالية أو صحة قيودها المحاسبية من مجرد وجود كود استدعاء.

## 1. نطاق التدقيق

المالية هنا ليست صفحة واحدة. راجعت الوحدة على مستوى المسارات والمكونات والتبعيات، وشملت:

1. **نظرة المالية والتنقل والصلاحيات**.
2. **الحسابات النقدية والبنكية:** البنوك، حسابات البنوك، الصناديق، عملات الصناديق، الحسابات المالية.
3. **البيانات المرجعية المالية:** فئات المصروفات وأسباب الدفع.
4. **العملات وأسعار الصرف:** راجعتها بسبب ارتباطها المالي ووجودها في مسارات Finance، مع تسجيل ملكية التنقل في Organization كمسألة مشتركة.
5. **الأرصدة والكشوف والتسويات:** أرصدة الأطراف والحسابات، كشف حساب الطرف، تسويات الأرصدة وعكسها.
6. **المدفوعات والسندات:** القائمة، إنشاء/تعديل المسودة، التفاصيل، الترحيل والعكس والتخصيصات والسلف.
7. **المصروفات:** القائمة، المراجعة، التفاصيل، الإيصالات والعكس.
8. **المصروفات المؤجلة وإعادة تقييم الفترات**.
9. **الرواتب الشهرية** بوصفها شاشة مالية مرتبطة بالموظفين.
10. **المحاسبة المرتبطة بالمالية:** دليل الحسابات وربط الحسابات، بوصفها نطاقاً مجاوراً وليس جزءاً من التدقيق التفصيلي لكل وظائف المحاسبة.

### خارج النطاق التفصيلي
- POS والمطابقة النقدية وإدارة الورديات، باستثناء أثرها في صلاحيات الحسابات النقدية والبنكية.
- المشتريات والمبيعات والمخزون والأطراف كميزات مستقلة؛ أذكر أي ارتباط أو خلل ظاهر فيها فقط.
- تدقيق SQL/ERD شاملاً أو مطابقة كل عمود وقيد ودالة.
- إثبات سلوك قاعدة البيانات الحية أو RLS أو نشر RPC.
- فحص بصري فعلي على متصفح أو جهاز لكل مقاس واتجاه وثيم.

## 2. المسارات والصفحات المفحوصة

| المجال | المسار | نوع الشاشة حسب السجل |
|---|---|---|
| Finance | `/finance` | Module Overview |
| Accounts | `/finance/accounts` | CRUD |
| Banks | `/finance/banks` | CRUD |
| Bank Accounts | `/finance/banks/:id/accounts` | CRUD ضمن نطاق البنك |
| Cashboxes | `/finance/cashboxes` | CRUD |
| Cashbox Currencies | `/finance/cashboxes/:id/currencies` | CRUD ضمن الصندوق |
| Master Data | `/finance/categories-reasons?kind=...` | CRUD يتغير حسب النوع |
| Currencies | `/finance/currencies` | CRUD |
| Exchange Rates | `/finance/exchange-rates` | CRUD |
| Balances | `/finance/balances` | Read-only |
| Statements | `/finance/statements/:partyId` | Read-only ledger/report |
| Balance Adjustments | `/finance/balance-adjustments` | CRUD index |
| Adjustment Detail | `/finance/balance-adjustments/:id` | Detail |
| Payments | `/finance/payments` | Read-only index + actions |
| Payment Editor | `/finance/payments/new` و`/:id` | Composite document / transaction dialog |
| Expenses | `/finance/expenses` | CRUD index / scoped document workflow |
| Expense Review | `/finance/expenses/review` | Read-only review list |
| Expense Detail | `/finance/expenses/:id` | Detail |
| Deferred Expenses | `/finance/deferred-expenses` | CRUD index + transaction operations |
| Revaluation | `/finance/revaluation` | Read-only period index |
| Revaluation Detail | `/finance/revaluation/:period` | Period detail / composite operation |
| Payroll | `/finance/payroll` | Monthly CRUD-like index |
| Payroll Employee | `/finance/payroll?employee=...` | Employee/month detail |
| Accounting — خارج المالية المباشرة | `/accounting/chart`, `/accounting/mapping` | Hierarchy exception |

## 3. الملفات الأساسية التي تمت مراجعتها

### Finance navigation and Core
- `lib/app/features/finance/presentation/finance_overview_screen.dart`
- `lib/app/features/finance/presentation/finance_permissions.dart`
- `lib/app/features/finance/presentation/routing/finance_routes.dart`
- `lib/app/features/finance/presentation/routing/finance_go_routes.dart`

### Accounts, banks, cashboxes and master data
- `lib/app/features/finance/banks/presentation/pages/banks_page.dart`
- `lib/app/features/finance/banks/presentation/banks_list_config.dart`
- `lib/app/features/finance/banks/presentation/bank_access.dart`
- `lib/app/features/finance/banks/presentation/dialogs/bank_editor.dart`
- `lib/app/features/finance/cashboxes/presentation/pages/cashboxes_page.dart`
- `lib/app/features/finance/cashboxes/presentation/cashboxes_list_config.dart`
- `lib/app/features/finance/cashboxes/presentation/cashbox_access.dart`
- `lib/app/features/finance/cashboxes/presentation/dialogs/cashbox_editor.dart`
- `lib/app/features/finance/financial_accounts/presentation/pages/financial_accounts_page.dart`
- `lib/app/features/finance/financial_accounts/presentation/financial_accounts_list_config.dart`
- `lib/app/features/finance/financial_accounts/presentation/financial_accounts_cubit.dart`
- `lib/app/features/finance/financial_accounts/presentation/financial_account_access.dart`
- `lib/app/features/finance/financial_accounts/presentation/dialogs/financial_account_editor.dart`
- `lib/app/features/finance/categories_reasons/presentation/finance_master.dart`
- `lib/app/features/finance/categories_reasons/presentation/finance_master_cubit.dart`
- `lib/app/features/finance/categories_reasons/domain/finance_master_models.dart`
- `lib/app/features/finance/categories_reasons/domain/finance_master_repository.dart`
- `lib/app/features/finance/categories_reasons/data/finance_master_repository_impl.dart`

### Currencies and FX
- `lib/app/features/finance/currencies/presentation/pages/currencies/currencies_screen.dart`
- `lib/app/features/finance/currencies/presentation/pages/currencies/currencies_list_config.dart`
- `lib/app/features/finance/exchange_rates/presentation/pages/exchange_rates/exchange_rates_screen.dart`
- `lib/app/features/finance/exchange_rates/presentation/pages/exchange_rates/exchange_rates_list_config.dart`
- `lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog.dart`

### Balances, statements and adjustments
- `lib/app/features/finance/balances/presentation/balances_page.dart`
- `lib/app/features/finance/balances/domain/balances_repository.dart`
- `lib/app/features/finance/balances/data/balances_repository_impl.dart`
- `lib/app/features/finance/statements/presentation/statement_page.dart`
- `lib/app/features/finance/statements/data/statement_repository.dart`
- `lib/app/features/finance/balance_adjustments/presentation/adjustments_page.dart`
- `lib/app/features/finance/balance_adjustments/presentation/adjustment_detail_page.dart`
- `lib/app/features/finance/balance_adjustments/data/adjustment_repository.dart`

### Payments, expenses and period operations
- `lib/app/features/finance/payments/presentation/pages/payment_vouchers_screen.dart`
- `lib/app/features/finance/payments/presentation/pages/payment_editor_screen.dart`
- `lib/app/features/finance/payments/presentation/pages/payment_voucher_detail.dart`
- `lib/app/features/finance/payments/presentation/cubit/payment_vouchers_list_cubit.dart`
- `lib/app/features/finance/payments/domain/payment_vouchers_repository.dart`
- `lib/app/features/finance/payments/data/payment_lookups.dart`
- `lib/app/features/finance/expenses/presentation/expenses_page.dart`
- `lib/app/features/finance/expenses/presentation/expense_review_page.dart`
- `lib/app/features/finance/expenses/presentation/expense_detail_page.dart`
- `lib/app/features/finance/expenses/data/expenses_repository.dart`
- `lib/app/features/finance/deferred_expenses/presentation/deferred_expense_page.dart`
- `lib/app/features/finance/deferred_expenses/data/deferred_expense_remote.dart`
- `lib/app/features/finance/revaluation/presentation/revaluation_page.dart`
- `lib/app/features/finance/revaluation/data/revaluation_remote.dart`
- `lib/app/features/finance/payroll/presentation/payroll_page.dart`
- `lib/app/features/finance/payroll/data/payroll_remote.dart`

### خارج النطاق المباشر، تمت مراجعته بسبب الارتباط
- `lib/app/features/accounting/presentation/accounting_screen.dart`
- `lib/app/features/org/presentation/organization_overview_screen.dart`
- `docs/briefs/module-overview.md`
- `docs/design/specs/ERP_NAVIGATION_REDESIGN_PLAN.md`

### قواعد ووثائق واختبارات
- `AGENTS.md`
- `docs/ui/screen_type_decision.md`
- `docs/ui/screen_registry.md`
- `docs/ui/screen_exceptions.md`
- `docs/ui/CRUD_SCREEN_UX_AUDIT_LIST_CONFIGS.md`
- `docs/ui/CRUD_SCREEN_UX_AUDIT_EDITORS.md`
- `docs/ui/editors.md`
- `docs/ui/enforcement.md`
- `docs/architecture/ARCHITECTURE_RULES.md`
- `docs/architecture/FEATURE_CHECKLIST.md`
- `docs/architecture/CORE_MAP.md`
- `docs/architecture/CORE_TEST_COVERAGE.md`
- `docs/briefs/finance-balances-a6.md`
- `docs/briefs/finance-statements-a7.md`
- `docs/briefs/finance-adjustments-a8.md`
- `docs/briefs/finance-banks.md`
- `docs/briefs/finance-bank-accounts.md`
- `docs/briefs/finance-cashboxes.md`
- `docs/briefs/finance-cashbox-currencies.md`
- `docs/briefs/finance-accounts.md`
- `docs/briefs/finance-categories-reasons.md`
- `docs/briefs/finance-accrual-revaluation-lists.md`
- `docs/briefs/finance-payroll-month.md`
- `docs/backend/DATA_MODEL.md`
- `docs/backend/pending_migrations/README.md`
- `test/architecture/feature_imports_test.dart`
- `test/architecture/crud_exceptions.dart`
- `test/features/finance/presentation/finance_accounting_overview_test.dart`
- `test/features/finance/presentation/finance_screens_responsive_test.dart`
- `test/features/finance/financial_accounts/financial_accounts_screen_test.dart`

## 4. الخلاصة التنفيذية

| المحور | النتيجة |
|---|---|
| اختيار قوالب القوائم | جيد إجمالاً؛ معظم القوائم تستخدم `CrudListScreen` ومحركه |
| تفاصيل الكيانات والمستندات | اختلافاتها مبررة عند كونها كشفاً أو سنداً أو مستنداً مركباً |
| محررات الحسابات والبنوك والصناديق | جيدة؛ `EntityEditor` و`FormSection` و`FormFieldRow` |
| Domain/Data | غير متجانس: وحدات لها Repository contracts وImplementations، وأخرى ما زالت تمرر Remote/Repository ملموساً من Data إلى Presentation |
| Core | لا توجد فجوة تبرر إنشاء محرك CRUD أو قالب مستند مالي جديد |
| الصلاحيات والتنقل | ظهرت فجوة واضحة في بطاقة البنوك داخل Finance Overview |
| UX | توجد نقاط كثافة في الإحصاءات ومراجعة حقول المحررات، لكن بعضها يحتاج تحققاً بصرياً قبل اعتباره عيباً |
| الاختبارات | توجد اختبارات وحدات وواجهات واستجابة لبعض الأجزاء، لكن التغطية ليست دليلاً على اكتمال كل تدفقات المالية |

**الاستنتاج:** لا أوصي بإنشاء قالب Core جديد. الأولوية هي توحيد حدود Domain/Data/Presentation، ومراجعة صلاحيات التنقل، وتصحيح مسارات Breadcrumb، ثم إغلاق اختبارات السلوك والتجاوب للمسارات الأقل تغطية.

## 5. نتائج وملاحظات مؤكدة

### FIN-01 — بطاقة البنوك ظاهرة دون شرط صلاحية في Finance Overview
- **التصنيف:** مخالفة سلوك واجهة/صلاحيات تنقل.
- **الأولوية:** متوسطة.
- **الدليل:**
  - `finance_overview_screen.dart`: إدخال `BankKeys.banks` موجود دائماً داخل مجموعة الحسابات ولا يحيط به شرط صلاحية.
  - `banks_page.dart`: الصفحة نفسها لا تسمح بالعرض إلا إذا كان `BankAccess.ready` ومعه `readAccounts` أو `manageBanks`.
  - `bank_access.dart`: يعرّف شروط القراءة والإدارة الفعلية.
  - `finance_accounting_overview_test.dart`: يختبر ظهور روابط المحاسبة لمستخدم accounting-only، لكنه لا يختبر اختفاء بطاقة البنوك عند عدم توفر أي grant للبنوك.
- **الأثر:** قد يرى المستخدم بطاقة تنقله إلى صفحة ترفض الوصول، بدلاً من إخفاء الرابط أو توضيح سبب عدم الإتاحة.
- **المعالجة المقترحة:** استخدام `BankAccess` نفسه في Overview، وإظهار البطاقة فقط عند تحقق `ready && (readAccounts || manageBanks)`. أضف اختباراً يثبت حالتي العرض والإخفاء. لا تنسخ قائمة الصلاحيات في موضعين.

### FIN-02 — Breadcrumb العملات وأسعار الصرف لا يعكس الوجهة/المالك بوضوح
- **التصنيف:** خلل UX/تنقل مؤكد من المصدر.
- **الأولوية:** متوسطة.
- **الدليل:**
  - `currencies_list_config.dart`: عنصر Breadcrumb بعنوان `FinanceKeys.title` ينفذ `context.go('/finance/currencies')`، أي يعود إلى مسار قائمة العملات نفسها بدلاً من الرجوع إلى Overview.
  - `exchange_rates_list_config.dart`: عنصر Breadcrumb بعنوان `FinanceKeys.title` يذهب إلى `/finance/currencies`، مع أن عنوانه الظاهر يقول Finance لا Currencies.
  - `organization_overview_screen.dart` يعرض العملات وأسعار الصرف ضمن مجموعة Organization.
  - `docs/briefs/module-overview.md` يحدد أن Organization تملك روابط العملات وأسعار الصرف في دليل التنقل، بينما Finance تعرض الحسابات والإعدادات المحاسبية والأرصدة.
- **الأثر:** اسم المسار الأب لا يطابق الوجهة، ومسار العملات يعيد المستخدم إلى الشاشة ذاتها. كما أن ملكية التنقل موزعة بين Organization وFinance.
- **المعالجة المقترحة:** حسم المسار الأب المعتمد (Organization Overview أو صفحة العملات كأب لأسعار الصرف)، ثم جعل label والوجهة يعكسان نفس المستوى. لا تنقل مجلدات أو Routes قبل فحص الروابط القديمة والـ deep links.

### FIN-03 — اعتماد Presentation على Data في أجزاء من المالية
- **التصنيف:** دين معماري/عدم اتساق في Clean Architecture.
- **الأولوية:** عالية.
- **الدليل المباشر:**
  - `statement_page.dart` يستورد `StatementRepository` و`StatementDocumentsRepository` من `data` ويستقبلها مباشرة.
  - `adjustments_page.dart` و`adjustment_detail_page.dart` يستوردان `AdjustmentRepository` و`AdjustmentLookups` من `data`.
  - `expenses_page.dart` و`expense_detail_page.dart` و`expense_review_page.dart` تستورد مستودعات وإيصالات من `data`.
  - `deferred_expense_page.dart` يستقبل `DeferredExpenseRemote` من `data`.
  - `revaluation_page.dart` يستقبل `RevaluationRemote` من `data`.
  - `payroll_page.dart` يستقبل `PayrollRemote` من `data`.
  - `payment_vouchers_list_cubit.dart` يستورد `PaymentLookups` من `data/payment_lookups.dart` ويحتفظ به كاعتماد مباشر.
  - `finance_go_routes.dart` يستورد عدة أصناف Data وينشئ بعضها مباشرة باستخدام `IApiClient` داخل بناء المسارات.
- **المقارنة الإيجابية داخل المالية نفسها:**
  - البنوك لديها `BanksRepository` في Domain وتنفيذ Data.
  - الصناديق لديها `CashboxesRepository` في Domain وتنفيذ Data.
  - الحسابات المالية لديها `FinancialAccountsRepository` في Domain وتنفيذ Data.
  - الأرصدة لديها `BalancesRepository` في Domain وتنفيذ Data.
  - فئات المصروفات وأسباب الدفع لديها `FinanceMasterRepository` في Domain وتنفيذ Data.
  - العملات وأسعار الصرف لديهما Repository contracts وUse Cases.
  - المدفوعات لديها `PaymentVouchersRepository` في Domain، لكن Lookup dependency ما زال Data ملموساً.
- **المشكلة:** اعتماد Presentation على أصناف Data يربط Cubits والصفحات بتفاصيل API/PostgREST/Storage ويجعل الاختبار أو استبدال مصدر البيانات أصعب. في المقابل، لا أرى أن كل ميزة تحتاج طبقات فارغة؛ المطلوب عقود عند الحدود التي أصبحت Data dependencies فعلية.
- **المعالجة المقترحة:**
  1. تعريف واجهات Domain مناسبة لـ statements/documents وadjustments/lookups وexpenses/receipts وpayroll وdeferred expenses وrevaluation.
  2. جعل Data implementations أو Remote adapters تطبق تلك العقود.
  3. نقل ربط التنفيذ إلى DI الخاص بالميزة، وترك route builder يطلب Cubits/Factories أو عقوداً مجهزة بدلاً من بناء API repositories بنفسه.
  4. نقل عقد `PaymentLookups` إلى Domain أو تعريف واجهة lookup مستقلة؛ لا تنقل Dio أو Storage إلى Domain.
  5. تنفيذ الترحيل تدريجياً مع اختبارات للعقد والسلوك، لا إعادة كتابة كل المالية دفعة واحدة.
- **تنبيه تصنيفي:** هذه ملاحظة عن اتجاه الاعتماد داخل Presentation، وليست ادعاءً بأن Data يستورد Presentation؛ لم أجد في العينة دليلاً على ذلك.

### FIN-04 — اختبار حدود الطبقات لا يغطي المخالفات داخل الميزة
- **التصنيف:** نقص في الحراسة المعمارية.
- **الأولوية:** عالية.
- **الدليل:**
  - `feature_imports_test.dart` يختبر الحدود بين Features ويمنع استيراد Feature أخرى إلا عبر Routes، ويمنع Core من الاعتماد على Features.
  - `ARCHITECTURE_RULES.md` يقرر استقلال Domain عن Flutter/Dio/Data/Presentation، ويمنع Data من استيراد Presentation.
  - لكن اختبار `feature_imports_test.dart` لا يفرض أن Presentation لا تعتمد على Data، ولا يحرس اعتماد Cubit على Remote/Data مباشرة.
- **المعالجة المقترحة:** حارس طبقات مستقل مع قواعد قابلة للاختبار: Domain لا يستورد Data/Presentation/Flutter/Dio؛ Data لا يستورد Presentation؛ Presentation لا تستورد Data إلا لاستثناء قديم موثق ومؤقت؛ DI هو موضع تركيب التنفيذ. يجب أن يتضمن الحارس self-tests موجبة وسالبة.

### FIN-05 — رابط Finance Overview لا يستخدم عقد وصول موحداً للبنوك
- **التصنيف:** فجوة اتساق صلاحيات مرتبطة بـ FIN-01.
- **الأولوية:** متوسطة.
- **الدليل:** يوجد `FinancePermissions.financialRead` للحسابات المالية والصناديق، و`BankAccess` بعقد قراءة/إدارة خاص بالبنوك. Overview لا يستعمل `BankAccess` في إدخال البنك، بينما صفحة البنوك تستعمله.
- **المعالجة المقترحة:** لا تنشئ صلاحية جديدة. أعد استخدام Access class الحالية لتوحيد القائمة والصفحة والاختبار.

## 6. مراجعة القوالب والمكونات — ما هو صحيح وما هو مبرر

| نوع الشاشة | القالب/المكون الصحيح | ما ظهر في التنفيذ |
|---|---|---|
| Finance Overview | `AppModuleOverviewTemplate` | مستخدم |
| البنوك/الصناديق/الحسابات | `CrudListScreen + CrudListConfig + CrudDataSection` | مستخدم |
| حسابات البنك/عملات الصندوق | محرك CRUD ضمن Parent Scope | مستخدم حسب سجل الشاشات |
| فئات المصروفات/أسباب الدفع | محرك CRUD مع Query-aware labels/columns/actions | مستخدم |
| العملات وأسعار الصرف | محرك CRUD | مستخدم |
| الأرصدة | `CrudListScreen` مع قدرات Read-only | مستخدم |
| كشف الحساب | محرك قائمة قراءة + رأس كشف وملخصات عملة منفصلة | مستخدم؛ الاختلاف مبرر لأنه تقرير Ledger |
| التسويات | قائمة CRUD + `DetailPageTemplate` + Transaction Dialog | مسجل ومستخدم |
| سند الدفع | `CrudListScreen` للفهرس، Transaction Dialog للمسودة، `DetailPageTemplate` للمرحّل | استثناء مستند مركب مسجل |
| المصروفات | محرك القائمة + محرر/تفاصيل وإجراءات مراجعة/عكس | مسجل |
| مراجعة المصروف | قائمة قراءة ذات إجراء مراجعة محدد | مصنفة Read-only، وليست CRUD تقليدياً |
| المصروف المؤجل | محرك القائمة + عمليات Accrue/Settle كحوارات معاملات | مسجل |
| إعادة التقييم | قائمة فترات قراءة + تفاصيل فترة وإجراءات دورة حياة | مسجل |
| الرواتب | قائمة شهرية + تفاصيل موظف/شهر وعمليات مالية مقيدة | مسجل |
| دليل الحسابات/الربط | Hierarchy مخصص مع AppTabs وEntityEditor | استثناء Hierarchy معتمد ومسجل |

**قرار Core:** لا تحوّل كشف الحساب إلى CRUD كيان، ولا سند الدفع أو التسوية أو إعادة التقييم إلى محرر كيان بسيط. محرك القائمة مناسب للفهرس، لكن دورة حياة المستند/التقرير تحتاج مكونات التفاصيل والعمليات. لا يوجد دليل يبرر قالب مالي عام جديد.

## 7. ملاحظات UX مسجلة سابقاً — أعيد تثبيتها دون تضخيمها

هذه النقاط موجودة في `CRUD_SCREEN_UX_AUDIT_LIST_CONFIGS.md` و`CRUD_SCREEN_UX_AUDIT_EDITORS.md`، وبعضها يحتاج فحصاً بصرياً قبل اعتباره مخالفة نهائية:

### FIN-UX-01 — الحسابات المالية تعرض مجموعتي إحصاءات
- **التصنيف:** خطر كثافة/اختلاف عرض غير محسوم.
- **الأولوية:** متوسطة.
- **الدليل:** `financial_accounts_list_config.dart` مع ملاحظة UX-004 في تدقيق القوائم.
- **المطلوب:** تحقق هل مجموعتا الإحصاءات تظهران معاً أم تتبدلان حسب الحالة/النوع. إن ظهرتا معاً وتسببتا في ازدحام، اجعل المجموعة الثانوية قابلة للطي أو ادمجها دون حذف الأعداد الدقيقة أو خلط العملات.

### FIN-UX-02 — الصناديق تعرض ثلاث بطاقات إحصاء
- **التصنيف:** خطر استجابة يحتاج تحققاً بصرياً.
- **الأولوية:** منخفضة إلى متوسطة.
- **الدليل:** `cashboxes_list_config.dart` وUX-005 في تدقيق المحررات/القوائم.
- **المطلوب:** راجع ترتيب البطاقات عند 360 و600 و900 و1200، ولا تصغّر الخط لمعالجة الازدحام. لا أصفه كخلل مثبت دون لقطة/تشغيل.

### FIN-UX-03 — تغطية شرح الحقول في المحررات المالية ليست شاملة
- **التصنيف:** نقص UX توثيقي/إرشادي.
- **الأولوية:** متوسطة.
- **الدليل:** UX-009 في `CRUD_SCREEN_UX_AUDIT_EDITORS.md` يذكر أن الجرد على مستوى الكيان ونقطة الإطلاق لم يكتمل، مع تحسينات helperKey لبعض الحقول.
- **المطلوب:** مراجعة الحقول التي لا يفسر اسمها أثرها المالي أو التشغيلي، مثل مصدر الحساب المالي وربط GL، سعر الصرف/الموافقة، الحساب المقابل، وتخصيص السلفة. أضف شرحاً فقط حيث يغير فهم المستخدم قراراً أو يمنع خطأ.

### FIN-UX-04 — فلاتر البنوك ليست مخالفة رغم أن filterControls فارغة
- **التصنيف:** اختلاف مبرر، لا تفتح له إصلاحاً.
- **الدليل:** `banks_list_config.dart` يستخدم `BankStatsBar` لتغيير حالة الاستعلام، و`bankActiveFilters` يعرض الشرائح النشطة. تم حسم UX-003 سابقاً.
- **القرار:** لا تضف فلتر حالة مكرراً في FilterBar.

## 8. سلامة النطاق المالي والصلاحيات — نقاط يجب الحفاظ عليها

هذه ليست مخالفات، بل قيود صحيحة وثّقتها المواصفات ويجب ألا تكسرها أي إعادة تصميم:

1. **الأرصدة A6:** القائمة قراءة فقط، وتفشل مغلقة للمستخدم ذي النطاق غير المتحقق؛ لا طلب أرصدة للمستخدم المقيد قبل تحقق REST/JWT. لا تجمع مبالغ عملات مختلفة ولا تستنتج صفراً عند غياب القيمة.
2. **الكشف A7:** Ledger append-only؛ عملة واحدة في كل تبويب، والملخصات تُحسب من الصفحات الكاملة قبل عرض الترقيم. لا تجعل الرصيد الجاري ظاهراً على ترتيب/فلترة غير متوافقة مع الترتيب الزمني.
3. **التسويات A8:** لا تغيّر الحالة مباشرة من الواجهة؛ Post/Reverse عبر RPC الموثق. احتفظ بمعرف المسودة عند فشل الترحيل، ولا تكرر العملية.
4. **الحسابات المالية:** فصل صلاحية رؤية الحساب عن صلاحية رؤية الرصيد؛ لا تعرض الرصيد لمجرد أن المستخدم يستطيع رؤية اسم الحساب.
5. **العملات وأسعار الصرف:** لا تغيّر العملة الأساسية أو رمزها أو بياناتها المقفلة من محرر عادي. لا تعتمد سعر صرف غير معتمد، ولا تخلط السعر التاريخي بالسعر الأحدث.
6. **المدفوعات:** احتفظ بالمبالغ الدقيقة وMoney/Decimal، ولا تجمع العملات المختلفة في إجمالي واحد. الترحيل والعكس وتخصيص السلف عمليات خادمية ذرية وليست CRUD عادي.
7. **المصروفات:** احتفظ بفرع العملية وصلاحية التشغيل، ولا تسمح بتغيير مستند مرحّل أو تجاوز مراجعة/عكس المصروف.
8. **المصروفات المؤجلة والرواتب وإعادة التقييم:** حافظ على request IDs/idempotency عند إعادة المحاولة وعلى نطاق الفرع والفترة والعملة.
9. **الصلاحيات في UI ليست بديلاً عن RLS/Backend authorization.** لم أتحقق من الخادم في هذه المهمة.

## 9. الملاحظات خارج نطاق المالية التي ظهرت أثناء التدقيق

### OUT-01 — العملات وأسعار الصرف مملوكة تنقلياً لـ Organization لكن ملفاتها ما زالت تحت finance
- **التصنيف:** ملاحظة ملكية/تنظيم Cross-feature، وليست خطأ تشغيل مثبتاً.
- **الأولوية:** متوسطة.
- **الدليل:**
  - `organization_overview_screen.dart` يعرض العملات وأسعار الصرف ضمن مجموعة Organization ويستورد Routes من Finance.
  - `docs/briefs/module-overview.md` يصف Organization بأنها تملك روابط الهيكل والعملات وأسعار الصرف.
  - `ERP_NAVIGATION_REDESIGN_PLAN.md` يذكر دراسة نقل `finance/currencies` و`finance/exchange_rates` إلى `org` وتنظيم عقود الاعتماد.
  - التنفيذ الحالي لا يزال في `lib/app/features/finance/currencies` و`lib/app/features/finance/exchange_rates`، والـ Routes تحمل مسارات Finance.
- **المعالجة المقترحة:** اعتبر النقل قرار ملكية مستقبلياً لا refactor شكلياً. قبل النقل، احصر مستهلكي CurrencyOptions/FX quotes والـ DI والروابط العميقة وواجهات Payment/Pricing/Purchasing. استخدم عقداً مشتركاً أو Integration boundary مناسباً ولا تسمح باستيراد Feature implementation مباشرة.

### OUT-02 — المحاسبة شاشة هرمية وليست CRUD، واستثناؤها مبرر
- **التصنيف:** اختلاف مبرر خارج النطاق المباشر.
- **الأولوية:** لا إصلاح لقالبها ضمن تدقيق المالية.
- **الدليل:** `accounting_screen.dart` يجمع دليل الحسابات وربط الحسابات في تبويبين، ويستخدم `AppPageBody` و`AppPageHeader` و`AppTabs` و`EntityEditor`. `screen_registry.md` و`screen_exceptions.md` يسجلان استثناء Hierarchy معتمداً للـ chart/mapping.
- **القرار:** لا تفرض CrudListScreen على هذا المسار؛ راجع اكتمال بيانات الدليل/الربط وصلاحياته في تدقيق Accounting منفصل.

### OUT-03 — الربط بين Finance وOrg وAccounting يجب أن يبقى عبر Routes أو عقود مشتركة
- **التصنيف:** خطر معماري عابر للميزات.
- **الأولوية:** متوسطة.
- **الدليل:** `finance_overview_screen.dart` يستورد `accounting_routes.dart` للتنقل، وOrganization يستورد Routes العملات وأسعار الصرف. هذا نمط مسموح للتنقل. أما نقل مستودعات أو Cubits أو Data implementations بين الميزات مباشرة فممنوع وفق ADR-0004.
- **المعالجة المقترحة:** حافظ على Routes للتنقل، وعلى contracts/DI للتكامل. لا تحل نقل الملكية باستيراد Data من Feature أخرى.

## 10. الاختبارات والحراسة

### أدلة الاختبارات الموجودة
- `finance_screens_responsive_test.dart`: يغطي أجزاء من رحلة المدفوعات ومحررها، العملات، أسعار الصرف، ومحرر المصروفات ضمن مصفوفة شاشات.
- `financial_accounts_screen_test.dart`: يختبر حالات صلاحية الحسابات المالية، منع طلب الرصيد عند غياب الصلاحية، ومصفوفة أحجام واتجاهات وثيمات.
- `finance_accounting_overview_test.dart`: يثبت ظهور روابط دليل الحسابات والربط لمستخدم accounting-only.
- اختبارات Finance Master موجودة للقائمة والمحرر وCubit والإحصاءات والمستودع.
- اختبارات العملات وأسعار الصرف وPayment domain موجودة بحسب نتائج البحث والملفات المفحوصة.
- `crud_screens_use_engine_test.dart` و`screen_registry_test.dart` يفرضان تصنيف القوائم ومحرك CRUD والاستثناءات.
- `feature_imports_test.dart` يحرس حدود Features، لكنه ليس حارساً لاتجاه الطبقات داخل الميزة.

### الفجوات المقترحة
1. اختبار Finance Overview مع مستخدم لا يملك أي صلاحية بنك والتأكد من إخفاء بطاقة البنوك.
2. اختبار Breadcrumb لكل من العملات وأسعار الصرف: النص والوجهة والرجوع المباشر.
3. اختبارات عقد للواجهات المقترحة في FIN-03 قبل فك اعتماد Presentation عن Data.
4. توسيع اختبار Responsive ليغطي كل المسارات المالية المسجلة، لا الاكتفاء بعينة.
5. اختبارات statements وadjustments وexpenses وpayroll وdeferred/revaluation تشمل scope, failure/retry, idempotency وcurrency isolation بحسب brief كل ميزة.
6. حارس طبقات مستقل عن حارس cross-feature imports.

**لا يوجد في هذا التدقيق تشغيل فعلي لهذه الاختبارات أو ادعاء بأن CI أخضر.**

## 11. ترتيب الإصلاح المقترح

| الأولوية | البند | لماذا |
|---|---|---|
| P1 | FIN-03: عقود Domain وفصل Data dependencies عن Presentation | أكبر دين معماري متكرر عبر عدة مسارات مالية |
| P1 | FIN-04: حارس طبقات داخل الميزة | يمنع رجوع المشكلة بعد الإصلاح |
| P2 | FIN-01/05: صلاحية بطاقة البنوك | يمنع رابطاً ظاهراً لا يقابله grant |
| P2 | FIN-02: تصحيح Breadcrumb وملكية العملات/FX | يصلح العودة والتنقل ويمنع ازدواجية الملكية |
| P2 | OUT-01: قرار نقل currencies/FX | يحتاج تحليل مستهلكين قبل نقل المجلدات |
| P2 | FIN-UX-01/03: مراجعة الإحصاءات وشرح الحقول | تقليل كثافة الواجهة وأخطاء الإدخال |
| P3 | FIN-UX-02: اختبار 3 بطاقات Cashboxes بصرياً | لا يوجد خلل بصري مثبت حالياً |

## 12. حدود ما تم إثباته والقرار النهائي

- ثبتت أنماط استخدام Core والقوالب من المصدر وسجل الشاشات.
- ثبتت استيرادات Data المباشرة إلى Presentation من الملفات المذكورة، ولم أصفها خطأً بأنها Data → Presentation.
- ثبت وجود رابط البنوك غير المشروط ومشكلة Breadcrumb من كود الواجهة.
- نقاط كثافة الإحصاءات وشرح الحقول مسجلة كاحتياج تحقق، لا كخلل بصري مؤكد.
- صلاحيات RLS ونتائج RPC والمحاسبة الفعلية لم تختبر.
- لم يتم تعديل Flutter/Dart أو Core أو Backend أو Supabase أو migrations أو اختبارات.
- لم يتم تشغيل Analyze أو CI، ولم يتم إنشاء PR أو دمج.

**القرار:** أصلح حدود المعمارية والصلاحيات والتنقل قبل أي إعادة تصميم شاملة. حافظ على محرك CRUD وقوالب المستندات الحالية؛ لا تضف Core template جديداً للمالية. نفّذ الترحيل على دفعات صغيرة حسب المجالات، لأن تعديل المستودعات والـ DI في المدفوعات/الأرصدة/التسويات قد يمس أكثر من شاشة أو مستهلك.
