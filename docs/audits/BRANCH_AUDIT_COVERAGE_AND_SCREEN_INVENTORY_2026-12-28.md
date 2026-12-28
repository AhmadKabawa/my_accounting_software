# خريطة تغطية التدقيق على الفرع: الشاشات والملفات التابعة وما لم يُفحص

- **المستودع:** `AhmadKabawa/my_accounting_software`
- **الفرع:** `docs/audit-pricing-parties-2026-12-27`
- **مرجع المقارنة:** `main` عند `56f4de0e3380e323e059684b2817c32b7b24a958`
- **تاريخ إعداد الخريطة:** 2026-12-28
- **المنهج:** قراءة GitHub ومقارنة refs وقراءة ملفات التدقيق الموجودة على الفرع. لا تشغيل للتطبيق أو الاختبارات، ولا تعديل لكود المنتج.

## 1. النتيجة التنفيذية للمقارنة

مقارنة `main...docs/audit-pricing-parties-2026-12-27` أظهرت:

- الفرع متقدم بـ **5 commits** عن مرجع `main`، ولا توجد commits متأخرة عنه وقت المقارنة.
- الملفات المختلفة عن `main` خمسة، وجميعها ملفات Markdown جديدة تحت `docs/audits/`.
- **لم يظهر أي ملف Dart أو SQL أو اختبار أو إعداد CI جديد في فرق الفرع عن main.**
- بالتالي لا يصح وصف هذه الملفات بأنها «شاشات أُضيفت إلى التطبيق». الذي أُضيف هو توثيق تدقيق لخمس وحدات/موضوعات.

| الملف المضاف مقارنة بـ main | نطاق التوثيق |
|---|---|
| `CATALOG_UI_CORE_AUDIT_2026-12-27.md` | Catalog والمنتجات والقوالب والـpickers وحدود Core |
| `PRICING_PARTIES_UI_CORE_AUDIT_2026-12-27.md` | التسعير والأطراف ومحرراتها |
| `FINANCE_UI_CORE_ARCHITECTURE_AUDIT_2026-12-28.md` | المالية ومساراتها والملفات المرتبطة |
| `PURCHASING_ORG_UI_CORE_AUDIT_2026-12-28.md` | المشتريات والتنظيم، مع مراجعة حدودية للمخزون |
| `WEEKLY_UI_CORE_SKILLS_AUDIT_2026-12-28.md` | ملاحظات الأسبوع على الواجهة والـCore والمهارات والتوثيق |

هذه المقارنة تثبت اختلاف الملفات بالنسبة إلى ref المقارن فقط؛ لا تثبت أن هذه المجالات أو الشاشات أُنشئت حديثاً في التطبيق.

## 2. معنى «الشاشة» وحدود الوحدة التي يجب تدقيقها

في هذا التقرير، كلمة **الشاشة** تعني **الوحدة الوظيفية الكاملة التي يصل إليها المستخدم وينفذ من خلالها مهمة**، لا ملف `*_screen.dart` أو `*_page.dart` منفرداً.

ويشمل نطاق الشاشة، بقدر ارتباطه الفعلي بها:

1. **الدخول والتنقل:** route، route registry، guards، deep links، breadcrumbs، سياق الفرع/الكيان، الوصول من القوائم واللوحات.
2. **الواجهة المركبة:** الصفحة، header، tabs، sections، panels، sidebars، tables، cards، tree، empty/loading/error states، responsive behavior وRTL.
3. **كل المحررات التابعة:** create/edit dialogs، صفحات التحرير، inline editors، محررات الأقسام والحقول، quick-add، confirmation dialogs، preview، واختيار الكيانات.
4. **دورة حياة العمل:** validation، dirty state، save/submit، cancel/close، unsaved-changes guard، retry، refresh، conflict handling، optimistic updates.
5. **الحالة والمنطق:** Cubit/BLoC/Controller، state/effect، coordinators، view-mode restore، filters، sorting، pagination، selection، orchestration.
6. **البيانات والعقود:** Domain models/use cases، repositories، data sources، mappers، API/REST/RPC، query parameters، permissions/RLS، migrations ذات الصلة.
7. **المكونات المشتركة:** Core templates/widgets، design tokens، shared pickers، shared formatters، dialogs، navigation shell، وسجل الاستثناءات.
8. **التحقق والتوثيق:** unit/widget/architecture/integration tests، screen registry، screen exceptions، feature recipes، backend contracts، والـbrief/decision records.

**قاعدة الربط:** إذا كان الملف يخدم الشاشة أو محررها أو تدفقها أو عقد بياناتها، فهو ضمن خريطة تبعيات الشاشة حتى لو كان في مجلد آخر. لكن لا يعني ذلك أن كل ملف مشترك يصبح ملكاً حصرياً لشاشة واحدة؛ المكوّن المشترك يُراجع مرة على مستوى Core ثم تُراجع طريقة استهلاكه في كل شاشة.

### مستويات الجرد

| المستوى | ماذا يعني | ما الذي يمكن ادعاؤه |
|---|---|---|
| L0 — ملف | قراءة ملف أو قائمة ملفات محددة | هذا الملف قُرئ فقط |
| L1 — مكوّن/تدفق | قراءة محرر أو picker أو section مع بعض مستهلكيه | هذا التدفق/المكوّن مغطى جزئياً |
| L2 — شاشة وظيفية | ربط route والصفحة والمحررات والحالة والبيانات والاختبارات ذات الصلة | الشاشة مغطاة ضمن الملفات والعلاقات التي تم تتبعها |
| L3 — ميزة | جرد جميع الشاشات والتدفقات والـsubfeatures التابعة للميزة | يمكن وصف الميزة بأنها مجرودة على مستوى الشاشات |
| L4 — التطبيق | جرد كل الميزات وكل علاقات الاستهلاك المشتركة | لا يُدّعى إلا بعد جرد آلي/يدوي شامل قابل لإعادة الإنتاج |

**مستوى التقارير الموجودة ليس موحداً:** بعضها L2 لعينة شاشات، وبعضها L1 لمكوّن picker، وبعضها L0/توثيق تنفيذ، وبعضها جرد ملفات أو routes. لا يوجد في الوثائق الحالية ما يثبت اكتمال L4 لكل التطبيق.

## 3. خريطة الشاشات والميزات التي وثقتها التقارير

القوائم أدناه هي **الشاشات/المسارات التي ظهرت في نطاق التقارير**، وليست ادعاءً بأن كل شاشة في الميزة قد فُحصت من جميع الطبقات.

### 3.1 Catalog

المصدر: `CATALOG_UI_CORE_AUDIT_2026-12-27.md` مع وثائق CAT-02 ذات الصلة.

**المساحات والشاشات التي شملتها الخريطة:**

- Catalog Hub.
- قوائم الكيانات المرجعية: Products، Product Types، Attributes، Option Sets، Categories، Brands، Tags، Colors، Size Systems، Size Groups، Sizes، Units، Collections، Materials، Fabric Types، Seasons، Countries، Age Groups، Sports، Care Instructions، Genders.
- Products list.
- Product Types list وProduct Type Details.
- Product Details / Product Workspace.
- Product Wizard وخطواته W1/W2.
- Product Quick Setup.
- Product Task Screen.
- أقسام تفاصيل المنتج التي ذُكرت: Basic، Categories، Attributes، Option Sets، Variants، Colors، Sizes، Barcodes، Images، Units، Pricing/Market Costs، والطباعة.
- Product Line وrollups وVariant Scope وlookup pickers.
- جداول العلاقات المضمنة في تفاصيل المنتج/نوع المنتج.

**المحررات والتدفقات التابعة التي يجب احتسابها ضمن الشاشة:**

- محررات السمات ومجموعات الخيارات.
- محررات الألوان والتسعير وتكلفة السوق.
- حقول اختيار العملة والجنس والكيانات.
- Wizard steps وQuick Add وunsaved-change guard.
- محررات/أقسام variants والباركود والصور والمقاسات.
- حفظ Product Workspace، dirty tracking، conflict handling، preview rail، والمهام.

**مستوى التغطية:** جرد ميزة واسع على مستوى المجالات والأنماط، مع قراءة عميقة لعينة من الملفات والعقود والاختبارات. ليس تدقيقاً سطراً بسطر لكل ملفات Catalog، ولا اختباراً حياً لكل محرر.

**أشياء لم تُحسم/لم تُفحص بالكامل:** كل مستهلك legacy picker على مستوى المستودع؛ كل حالات كل محرر؛ كل مسارات REST/RPC/RLS/Storage؛ السلوك المرئي الفعلي على الأجهزة؛ وكل أقسام Catalog غير المذكورة في العينة.

### 3.2 Pricing & Parties

المصدر: `PRICING_PARTIES_UI_CORE_AUDIT_2026-12-27.md`، مع `PRICE_FIX_1_IMPLEMENTATION.md` وبعض سجلات التنفيذ.

**Pricing:**

- Pricing Overview.
- Price Lists list/editor/loader.
- Price Rules list/editor/loader.
- Price Alerts.
- Product Pricing داخل Product Details.
- Product Price Form وMarket Cost Form.
- Price Card dialog، اختيار المنتجات/التصنيفات/الوسوم/الماركات/أنواع المنتجات، أهداف ربط القاعدة، وجداول/ملخصات أثر السعر.

**Parties:**

- Parties Overview.
- Customer/Supplier list.
- Party Detail.
- Party children/roles.
- Party Role Editor.
- Address Editor.
- Party lookup fields.
- بيانات الهوية والأدوار والعناوين والرموز والبريد.

**مستوى التغطية:** L2 لعينة واسعة من صفحات/محررات Pricing وParties كما في جدول التقرير، مع ملاحظات مصدرية. ليس إثباتاً بأن جميع الحالات التشغيلية أو جميع استدعاءات Backend قد اختُبرت.

**غير محسوم:** التشغيل الحي لعمليات lookup/RPC، مصدر توليد customer_code/supplier_code، قرار البريد والعناوين، إعادة إنتاج كل مشاكل تفاصيل الأطراف، وسلوك الصلاحيات الفعلي.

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

## 6. ما لم يُفحص على مستوى المستودع/الميزات

بحسب حدود التقارير المقروءة، تبقى الموضوعات التالية خارج التغطية الشاملة أو غير مثبتة:

1. **POS والكاشير:** أجهزة نقاط البيع، شاشات البيع، جلسات الكاشير، المرتجعات، سجل المبيعات، تدفقات الدفع والتسوية الخاصة بها. ذُكرت مسارات POS في تقرير Purchasing/Org ضمن حدود ظهورها فقط، لا كتدقيق شاشة.
2. **Inventory بالكامل:** المخزون/الأرصدة/الحركات/التحويلات/التسويات ذُكرت بعض مساراته حدودياً؛ لا يوجد هنا إثبات تدقيق كل محرراته وتوابعه وعمليات Backend.
3. **Accounting بالكامل:** الملاحظة الأسبوعية تخص دليل الحسابات/الشاشة الهرمية وبعض التحميل. لا تشمل كل دليل الحسابات، القيود، السنوات/الفترات، التقارير، التسويات، أو المحررات المرتبطة.
4. **الموارد البشرية والرواتب:** تقرير Finance أدرج Payroll كمسار، لكن لا يثبت جرد كل شاشات الموظفين وملفاتهم وتدفقات الرواتب أو صحة أثرها الفعلي.
5. **Profile وSettings وAdministration وبقية الوحدات:** لا يوجد في التقارير الخمسة الجديدة تدقيق شامل لها، حتى لو ظهرت بعض ملفاتها في قوائم معايير/جرد أخرى.
6. **الشاشات المشتركة/العامة:** Splash، Search، notifications، global dialogs، import/export، attachment viewers، print flows، وغيرها تحتاج جرداً مستقلاً بحسب routes الفعلية.
7. **كل المحررات التابعة:** لم يُثبت وجود inventory كامل لكل محرر فرعي وحقول inline وquick-add وحوار تأكيد لكل شاشة في جميع الميزات.
8. **كل علاقات الاستهلاك:** لم يثبت تتبع كل مستهلك لكل Core widget أو picker أو dialog أو formatter على مستوى التطبيق.
9. **Backend الحي:** لا توجد نتيجة شاملة لتشغيل كل REST/RPC أو التحقق من RLS/grants والبيانات الفعلية لكل ميزة.
10. **الأداء:** لا توجد قياسات شاملة لعدد الطلبات أو زمن التحميل أو حجم payload أو إعادة البناء أو استهلاك الذاكرة.
11. **التشغيل البصري:** لم تُشغّل كل الشاشات على أجهزة/أحجام فعلية في هذه المهمة. لا تُحوّل ملاحظات source review إلى عيوب بصرية مؤكدة.
12. **CI والاختبارات على HEAD الحالي:** لا يوجد ادعاء بأن جميع الاختبارات والتحليل والتنسيق شُغلت على commit الفرع الذي أُعدت عليه هذه الخريطة.

## 7. قواعد الجرد المطلوبة من الآن فصاعداً

1. **ابدأ من routes وسجل الشاشات، لا من أسماء ملفات الصفحات فقط.** استخرج كل route ثم اربطه بالصفحة والـfeature.
2. **لكل route، ابنِ Screen Unit Inventory** يتضمن: الصفحة، sections/tabs، كل المحررات والحوارات، state owners، use cases، repositories/data sources، routes التابعة، permissions، tests، docs.
3. **اتبع الاستيرادات والملكية في الاتجاهين:** ما الذي تستعمله الشاشة؟ ومن هم المستهلكون الآخرون للمكوّن المشترك؟ لا تنسب Core widget إلى ميزة واحدة.
4. **صنّف الشاشات المركبة:** قائمة، تفاصيل، مستند مركب، هرمية، wizard، dashboard، workspace، read-only/report. لا تفرض قالب CRUD على أنواع أخرى.
5. **لا تساوِ بين جرد الملفات وعدد الشاشات.** عدد الملفات، routes، وحدات الشاشة، المحررات، والاختبارات أرقام منفصلة.
6. **لا تساوِ بين وجود الاختبار وتشغيله.** سجّل هل الاختبار موجود، وهل شُغّل، وعلى أي SHA، ونتيجته.
7. **افصل المصدر عن التشغيل:** قراءة Dart تثبت تركيباً في الكود؛ لا تثبت RPC أو RLS أو تجربة المستخدم وقت التشغيل.
8. **وثّق الاستثناءات:** كل شاشة لا تستخدم Core template أو shared component تسجل سبباً ونطاقاً ومالك قرار.
9. **حدّث الخريطة بعد كل PR:** أي شاشة أو محرر أو تدفق جديد يضاف إلى Screen Unit Inventory وscreen_registry، وأي حذف يحدّث علاقات المستهلكين والاختبارات.
10. **صور الشاشة ليست شرطاً:** لا يُطلب التقاط screenshots أو فيديو أو رفع صور. يمكن توثيق الفحص اليدوي والاختبارات نصياً مع البيئة والحالات التي جُربت.

## 8. مستوى الجرد الذي يمكن اعتماده حالياً

- **على مستوى فرق الفرع عن main:** L0 مؤكد؛ خمسة ملفات توثيق مضافة، ولا تغييرات شاشة/تطبيق ظاهرة في المقارنة.
- **على مستوى وحدات Catalog/Pricing & Parties/Finance/Purchasing & Organization:** جرد routes وشاشات رئيسية على مستوى L2 لعينة واسعة، مع تفاوت واضح في عمق تتبع المحررات والطبقات.
- **على مستوى Core pickers وsidebar وCRUD widgets:** L1 لمكونات/مستهلكين محددين؛ لا يوجد إثبات استهلاك شامل لكل التطبيق.
- **على مستوى Brands:** سجل معالجة عميق تاريخي، لكنه يحتاج مطابقة HEAD الحالي وإعادة تحقق.
- **على مستوى التطبيق كله:** أقل من L3 الشامل؛ لا يصح إعلان أن كل الشاشات أو كل المحررات مدققة.

## 9. حدود هذه الخريطة

- هذه الخريطة مبنية على مقارنة GitHub وقراءة الوثائق المذكورة في الفرع؛ ليست إعادة تدقيق لكل ملف Dart في المستودع.
- أسماء المسارات مأخوذة من جداول ونطاقات التقارير الموجودة، ولا تعني أن كل مسار ما زال نشطاً في HEAD الحالي ما لم يُراجع route registry نفسه.
- التقارير التاريخية قد تشير إلى فروع وقواعد commits مختلفة؛ يجب الاحتفاظ بمرجعها الأصلي وعدم إسقاط حالتها على الفرع الحالي بلا مقارنة.
- لم يُشغّل التطبيق أو الاختبارات أو CI، ولم تُجرَ اتصالات Backend أو Supabase ضمن إعداد هذه الخريطة.
- لم يُعدّل أي كود تطبيقي أو backend؛ هذا الملف يضيف توضيحاً للتغطية ومستوى الجرد فقط.
