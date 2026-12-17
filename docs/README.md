# فهرس الوثائق — VAUDE ERP

## من أين أبدأ

0. [خريطة المشروع وحالة التنفيذ وخطة الأولويات](PROJECT_MAP_AND_ROADMAP.md): نقطة البداية لمعرفة بنية المستودع، وما نُفّذ في Flutter، وما بقي، وترتيب العمل.
1. [`../AGENTS.md`](../AGENTS.md) و[`../CLAUDE.md`](../CLAUDE.md): تعليمات العمل على المستودع.
2. [`product/V1_SCOPE.md`](product/V1_SCOPE.md): ما يُبنى في الإصدار الأول وبأي ترتيب.
3. [`OPEN_DECISIONS.md`](OPEN_DECISIONS.md): المحسوم والمؤجل والمفتوح.
4. [`design/specs/CAT-02_product_details.md`](design/specs/CAT-02_product_details.md): المرجع الوحيد لواجهات المنتج وخريطة تنفيذ CAT-02.
5. [`design/README.md`](design/README.md): منهجية UI/UX وقالب مواصفات الشاشات ومواصفات CAT-07 وCAT-01.
6. [`decisions/CAT-02_decisions_log.md`](decisions/CAT-02_decisions_log.md): سجل قرارات R1–R11 والقرارات التي حلّت محل قرارات أقدم.

## خريطة المرجعية (عند التعارض أيهما يغلب)

| الموضوع | المرجع | يليه |
|---|---|---|
| البيانات والدوال وأكواد الأخطاء | القاعدة نفسها، ثم [`backend/DATA_MODEL.md`](backend/DATA_MODEL.md) (قرار-51) | [`backend/SUPABASE_API_INTEGRATION.md`](backend/SUPABASE_API_INTEGRATION.md) و[`backend/GET_MY_ACCESS.md`](backend/GET_MY_ACCESS.md) |
| السلوك والسيناريوهات | [`product/scenarios/`](product/scenarios/README.md) | سجل القرارات `A4_decisions_log.md` |
| مرجع واجهات المنتج وتنفيذ CAT-02 | [`design/specs/CAT-02_product_details.md`](design/specs/CAT-02_product_details.md) | [سجل CAT-02](decisions/CAT-02_decisions_log.md) وسجل السيناريوهات التاريخي `product/scenarios/A4_decisions_log.md` |
| الشاشات والتنقل | [`product/ERP_Screen_Navigation_Map.md`](product/ERP_Screen_Navigation_Map.md) | [`product/ERP_System_Dependency_Map.md`](product/ERP_System_Dependency_Map.md) |
| المكوّنات (وترتيب العمل وقوالب التكليف) | [`product/Missing_UI_Components_Priority_Plan.md`](product/Missing_UI_Components_Priority_Plan.md) وترتيب العمل [`COMPONENT_WORK_ORDER.md`](product/COMPONENT_WORK_ORDER.md) | الكود في `lib/app/core/presentation` |
| مظهر التصميم (توكنز وألوان وخطوط) | **الكود**، ثم [`architecture/DESIGN_SYSTEM.md`](architecture/DESIGN_SYSTEM.md) | ADR-0003 |
| المنصات (ويب الآن، هاتف وWindows لاحقاً) | [`architecture/PLATFORM_STRATEGY.md`](architecture/PLATFORM_STRATEGY.md) | قرار-82 |
| الهندسة والحدود بين الطبقات | [`architecture/ARCHITECTURE_RULES.md`](architecture/ARCHITECTURE_RULES.md) | ADR في `architecture/ADR/` |

القاعدة: القاعدة (Supabase) مصدر الحقيقة للبيانات، فإن خالفتها وثيقة صُحّحت الوثيقة (قرار-51).

## المجلدات

| المجلد | المحتوى |
|---|---|
| `architecture/` | المعمارية والـ Core والتصميم والترجمة والأمان وقرارات ADR |
| `backend/` | نموذج البيانات وتكامل Supabase وعقد `get_my_access` |
| `product/` | نطاق v1، السيناريوهات (مقسمة بالوحدة)، خريطة الشاشات والاعتماديات، خطة المكوّنات |
| `design/` | منهجية تحليل UI/UX، قالب مواصفة الشاشة، ومواصفات الشاشات المعتمدة (CAT-02 في `design/specs/`) |
| `decisions/` | سجلات القرارات التفصيلية حسب الوحدة، ومنها CAT-02 |
| `reports/` | تقارير المراجعة والتحقق، ومنها [مراجعة Sidebar والكتالوج 2026-11-29](reports/SIDEBAR_CATALOG_UX_AUDIT_2026-11-29.md)، و[Hardening وSidebar Polish](reports/fix-hardening-sidebar-polish.md)، و[تقرير تكامل Shell/Sidebar/Countries/Colors/Catalog Sort](reports/integration-shell-sidebar-countries-colors-catalog-sort-ux.md) |
| `OPEN_DECISIONS.md` | سجل واحد للنقاط المفتوحة والمؤجلة |

## قواعد صيانة الوثائق

- لا تُنسخ قاعدة من مرجعها إلى وثيقة أخرى؛ تُوضع إحالة (ADR-0001 بند 8).
- لا تُثبَّت أعداد تتقادم (عدد الملفات أو الأسطر).
- أي تغيير على قاعدة البيانات يحدّث «سجل التطويرات» في `backend/DATA_MODEL.md` ضمن الـPR نفسه، مع فصل حالات مكتوب/مطبَّق/متحقَّق وإرفاق دليل الاختبار المناسب.
- بند مفتوح جديد يُضاف إلى `OPEN_DECISIONS.md` فقط.
- قرار جديد يأخذ الرقم التالي في `product/scenarios/A4_decisions_log.md`.


## CAT-02 — مراجع القرار والتنفيذ

- المواصفة وخريطة الشاشات: [`design/specs/CAT-02_product_details.md`](design/specs/CAT-02_product_details.md).
- سجل القرارات المعتمدة والمؤجلة وأسئلة الاعتماد: [`decisions/CAT-02_decisions_log.md`](decisions/CAT-02_decisions_log.md).
- النقاط المفتوحة العامة: [`OPEN_DECISIONS.md`](OPEN_DECISIONS.md).
- حقول وجداول وقيود Supabase: [`backend/DATA_MODEL.md`](backend/DATA_MODEL.md).
- طلبات Backend وحالة تنفيذها: [`backend/BACKEND_REQUESTS.md`](backend/BACKEND_REQUESTS.md).
- نطاق V1: [`product/V1_SCOPE.md`](product/V1_SCOPE.md).

`docs/design/specs/CAT-02_product_details.md` هو المسار المعتمد على فرع `vscode`. لا تُنشأ نسخة ثانية في `docs/product/`; إذا عُثر على نسخة تاريخية هناك في فرع آخر، تُعامل كمصدر تاريخي ويُشار إلى هذه المواصفة كمرجع التنفيذ الحالي.
