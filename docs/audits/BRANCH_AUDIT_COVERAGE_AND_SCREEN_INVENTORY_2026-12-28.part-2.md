### 3.3 Finance

المصدر: `FINANCE_UI_CORE_ARCHITECTURE_AUDIT_2026-12-28.md`.

**المسارات المسجلة في التقرير:**

- Finance Overview.
- Accounts.
- Banks وBank Accounts.
- Cashboxes وCashbox Currencies.
- Finance Master Data / Categories-Reasons.
- Currencies وExchange Rates.
- Balances وStatements.
- Balance Adjustments وAdjustment Detail.
- Payments وPayment Editor وPayment Voucher Detail.
- Expenses وExpense Review وExpense Detail.
- Deferred Expenses.
- Revaluation وRevaluation Detail/Positions.
- Payroll وPayroll Employee/Month detail.

**ملفات وتدفقات مرتبطة فحصها التقرير أو أشار إليها:**

- محررات البنك والصندوق والحساب المالي.
- محرر سعر الصرف.
- payment transaction dialog / composite editor.
- تفاصيل سند الدفع.
- expense review/detail.
- deferred expense transaction dialogs.
- adjustment reversal reason.
- صلاحيات Finance Overview وroute access.
- Accounting وOrganization كحدود ارتباط خارج النطاق المالي المباشر.

**مستوى التغطية:** L2 لعينة كبيرة من المسارات والملفات المسماة. التقرير يذكر مراجعة الملفات الأساسية، لكنه لا يثبت تشغيل كل شاشة أو اكتمال تتبع كل محرراتها وبياناتها.

**غير محسوم:** RLS والصلاحيات الحية، RPC والآثار المحاسبية، الأداء وعدد الطلبات، كل responsive states، واختبارات statements/expenses/payroll/deferred/revaluation على backend فعلي.

### 3.4 Purchasing & Organization

المصدر: `PURCHASING_ORG_UI_CORE_AUDIT_2026-12-28.md`.

**Purchasing:**

- Purchasing Overview.
- Purchase Invoices list.
- Purchase Invoice New/Form.
- Purchase Invoice Details ودورة حياة المستند.

**Organization:**

- Organization Overview.
- Branches list وBranch Details.
- Branch Warehouses.
- Central Warehouses.
- Employees list.

**Inventory — مراجعة حدودية فقط:**

- Inventory Balances.
- Variant Inventory.
- Transfers list وTransfer Detail/Editor.
- Adjustments list وCount/Adjustment Detail.

**محررات/تدفقات تابعة:**

- Purchase Invoice form editor ومكونات السطور/الحفظ.
- تفاصيل فاتورة الشراء وإجراءات دورة الحياة.
- Branch/Warehouse Entity Editors.
- Transfer editor والمنتجات والاختيارات.
- Count/Adjustment document editor.
- صلاحيات الوصول ونطاق الفرع.
- اعتماد Inventory على Count Data وTransfer Data كما ورد في الملاحظات.

**مستوى التغطية:** L2 للمسارات الأساسية للمشتريات والتنظيم، وL1/L2 حدودي للمخزون. لا يعني هذا تدقيق كل subfeature في Inventory أو POS.

**غير محسوم:** تشغيل إنشاء/ترحيل فاتورة شراء وأثرها المحاسبي والمخزني، REST/RPC/RLS الحية، الأداء، السلوك البصري واللمسي، اختبارات Flutter/Analyze/CI في سياق هذا التدقيق.

### 3.5 Accounting

المصدر: `WEEKLY_UI_CORE_SKILLS_AUDIT_2026-12-28.md` وتقاطعات تقرير Finance.

- Accounting Chart / دليل الحسابات.
- Accounting Mapping.
- شاشة المحاسبة الهرمية ومسار تحميلها وصلاحياتها.

**مستوى التغطية:** ملاحظة عينة على `accounting/presentation/` و`accounting_screen.dart` وسلوك listener/تحميل. ليست مراجعة ميزة Accounting كاملة ولا جرداً لكل محررات الحسابات أو القيود أو التقارير.

**غير محسوم:** بقية الشاشات المحاسبية، كل محررات الحسابات والقيود، أثر إعادة التحميل الفعلي وعدد الطلبات، الاختبارات الحية، وتكامل دفتر الأستاذ.

### 3.6 Brands & Colors — تقارير معالجة تاريخية

المصادر: `brands_remediation.md` و`ui_crud_3b_line_counts.md`.

- Brands list/editor/filters/table/cards/stats/logo upload.
- Colors list/editor/filters/table/stats/identity/appearance.
- AppFormDialog وAppDataTable وFilterBar وstats components كعناصر Core مرتبطة.

**مستوى التغطية:** سجل معالجة تفصيلي لميزة Brands، وجرد أسطر presentation لعينة Brands/Colors. هذه الوثائق تصف مراحل تنفيذ تاريخية ونتائج CI مختلفة، ولا يجوز اعتبار كل حالة فيها حالة HEAD الحالي دون مطابقة SHA/الفرع لكل مرحلة.

**غير محسوم:** إعادة تشغيل التنسيق والتحليل والاختبارات على HEAD الحالي، اكتمال معالجة Colors بمستوى Brands، وحالة كل ملاحظة تاريخية بعد تغييرات لاحقة.

## 4. بقية وثائق التدقيق الموجودة في docs/audits

تم حصر 17 ملفاً في مجلد `docs/audits/` على الفرع وقت إعداد هذه الخريطة. خمسة منها هي الملفات الجديدة مقارنة بـ main في المقارنة أعلاه، والاثنا عشر الباقية كانت موجودة في شجرة الفرع وقت القراءة؛ وجودها في المجلد لا يعني أنها أُضيفت في commits الخمسة الأخيرة.

| الوثيقة | موضوعها | مستوى/حد التغطية الذي تسمح به الوثيقة |
|---|---|---|
| `CAT02_LEGACY_PICKER_CONSUMER_AUDIT.md` | legacy picker wrappers ومستهلكو CAT-02 | L1؛ صرّحت الوثيقة أنها ليست إثباتاً لكل مستهلكي المستودع |
| `CAT02_PRODUCT_SCREEN_GAPS_BASELINE.md` | baseline لفجوات Product Details وخطوات CAT-02 | L1/L2 baseline على SHA/فرع سابق؛ ليست وصفاً تلقائياً للحالة الحالية |
| `CATALOG_UI_CORE_AUDIT_2026-12-27.md` | Catalog | L2 لعينة موسعة، لا فحص كل الملفات |
| `ENTITY_PICKER_CONSUMERS_AUDIT.md` | Core Entity/Lookup Picker ومستهلكوه | L1؛ البحث الشامل عن جميع المستهلكين موسوم NOT_VERIFIED |
| `FINANCE_UI_CORE_ARCHITECTURE_AUDIT_2026-12-28.md` | Finance | L2 لعينة واسعة من المسارات والملفات |
| `PRICE_FIX_1_IMPLEMENTATION.md` | حالة تنفيذ/تحقق PRICE-FIX-1 | سجل تنفيذ وتحقق متعدد المراحل؛ يجب قراءة حالة كل migration/PR على حدة |
| `PRICING_PARTIES_UI_CORE_AUDIT_2026-12-27.md` | Pricing & Parties | L2 لعينة موسعة |
| `PRODUCT_MODEL_CODE_SCHEMA_INSPECTION.md` | مخطط model_code وترحيله/اختباره | L0/L1 لموضوع schema محدد، وليس جرد شاشة |
| `PURCHASING_ORG_UI_CORE_AUDIT_2026-12-28.md` | Purchasing & Organization وحدود Inventory | L2 للمشتريات والتنظيم، وL1/L2 حدودي للمخزون |
| `SCREEN_STANDARD_AUDIT.md` | معيار الشاشة/قوالب Core | تدقيق معياري/مكونات، وليس جرداً كاملاً لشاشات التطبيق |
| `UI_SAAS_VERIFY.md` | تحقق واجهات SaaS وCore widgets وبعض سلوك Brands | L1 لمكونات/حالات محددة؛ الاختبارات المشار إليها لم تُشغّل في سياق الوثيقة |
| `WEEKLY_UI_CORE_SKILLS_AUDIT_2026-12-28.md` | ملاحظات أسبوعية على UI/Core/skills/docs | عينة مواضيع؛ صرّحت بما لم يُفحص |
| `brands_remediation.md` | سجل إصلاح Brands ومراحله | سجل تنفيذ تاريخي للميزة؛ يلزم مطابقة HEAD الحالي |
| `cat02_p4_progress.md` | تقدم تنفيذ CAT-02 P4/Wizard | تقرير تقدم على فرع/قاعدة تاريخية؛ لا يثبت أن كل ما فيه جزء من HEAD الحالي |
| `catalog-usage-sort-audit.md` | فرز usage في Attributes/Option Sets/Product Types وجداول الربط | L1 لمشكلة query/table محددة |
| `sidebar-navigation-ux.md` | سلوك Sidebar والتنقل | L1 لمكوّن Shell والتنقل؛ تقرير فرع سابق وحالة CI فيه pending |
| `ui_crud_3b_line_counts.md` | عدّ أسطر presentation في Brands/Colors | L0 جرد ملفات/أسطر، لا تقييم سلوك الشاشة |

## 5. تعريف «ما لم يُفحص» على مستوى الشاشة

لا يكفي أن يذكر التقرير اسم صفحة حتى نعتبر الشاشة مدققة بالكامل. لكل شاشة يجب أن تكون هناك خريطة تغطية صريحة للطبقات التالية:

| طبقة الشاشة | الحد الأدنى الذي يجب تسجيله | متى تُعد غير مفحوصة؟ |
|---|---|---|
| Route/access | route، registry، guard، permission، branch/entity scope | إذا ذُكر اسم الصفحة دون تتبع دخولها وصلاحيتها |
| UI composition | الصفحة وكل tabs/sections/panels/overlays | إذا قُرئ page root فقط |
| Editors | كل create/edit/inline/quick-add dialogs والحقول والـpickers | إذا لم تُقرأ ملفات المحررات أو لم تُحصر |
| State/lifecycle | Cubit/BLoC، load/refresh، validation، dirty/save/close/conflict | إذا لم تُتبع حالات الشاشة وتفاعلاتها |
| Data/domain | use cases، repository، datasource، mapper، API/RPC | إذا توقفت القراءة عند UI |
| Backend/security | migrations، RPC، REST، RLS، grants، tenant/branch scope | إذا لم يُفحص backend الحي أو ملفات العقود؛ يجب تمييز الاثنين |
| Core/shared | template/widgets/pickers/dialogs التي تستخدمها الشاشة | إذا لم يُراجع عقد المكوّن أو الاستثناء |
| Tests | unit/widget/architecture/integration ذات الصلة | إذا جُردت أسماء الاختبارات فقط أو لم تُشغّل |
| Runtime/visual | تشغيل الشاشة، RTL، mobile/desktop، light/dark، loading/error/empty | إذا لم يتم التشغيل/الفحص المباشر |

يجب أن تكون الحالة لكل طبقة واحدة من: **مفحوصة بالمصدر**، **مفحوصة بالاختبار دون تشغيل ضمن هذه المهمة**، **اختُبرت فعلياً**، **لم تُفحص**، أو **غير منطبق مع سبب**.

