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

