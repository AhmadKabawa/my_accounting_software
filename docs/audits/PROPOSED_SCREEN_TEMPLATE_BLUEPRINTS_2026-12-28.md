# مخططات القوالب وتجربة الاستخدام — مقترحات غير معتمدة
مرجع [شجرة الأنواع](../ui/screen_type_decision.md) و[المعيار](../ui/screen_standard.md). لا أسماء APIs جديدة باعتبارها موجودة. القالب تركيب وقدرات لا شاشة جامدة. كل قدرة نعم/لا مع سبب وعقد بيانات وصلاحية.

## الهيكل العام
سطح المكتب: مسار وهوية وعنوان وإجراء أساسي ← سياق فرع/فترة ← ملخص عند انطباقه ← أدوات ← محتوى ← إجراءات/حالة. الهاتف: ترتيب القراءة نفسه، أعمدة تتكدس، فلاتر قابلة للفتح، footer ثابت فقط للعملية التي تحتاجه. لا تكرار scroll ولا أبعاد خارج tokens. RTL/LTR وlight/dark، 360/600/900/1200 حسب المعيار. لوحة المفاتيح والتركيز والـscreen reader، نص طويل وأرقام وعملات.

## كتالوج الأنواع
| النوع | الشكل من الأعلى للأسفل | Core الحالي / اتجاه التطوير |
|---|---|---|
| CRUD | عنوان+إضافة، 2–4 مؤشرات، بحث/فلتر/فرز/عرض، جدول أو بطاقات، paging | CrudListScreen/Config، ListStatsBar، FilterBar؛ توحيد query |
| Read-only | نفس القائمة دون mutation، سياق وتاريخ وتصدير إن دعم | CrudCapabilities؛ audit immutable |
| Detail | عنوان+status، هوية ومبلغ، إجراءات، حقول، علاقات وتاريخ جانبي | DetailPageTemplate/AppDetailHeader؛ tabs عند حاجة |
| Entity editor (قدرة تركيبية) | عنوان وسياق، أقسام حقول، أخطاء موضعية، حفظ/إلغاء | EntityEditor/FormSection/FormFieldRow؛ conflict/dirty |
| Composite document | هوية وحالة، أطراف/مستودعات، سطور، إجماليات، إجراءات lifecycle | AppPageBody/Header/DataTable؛ دراسة shell مشترك |
| Hierarchy | عنوان وملخص، بحث وفلترة، شجرة expandable، تفاصيل العقدة | AppPageBody/FormPageTemplate؛ tree component مقترح |
| Settings | نطاق وقيمة فعالة، أقسام سياسة، override ومصدره، حفظ | SettingsPageTemplate؛ inherited/explicit |
| Report/dashboard | فترة ونطاق، KPIs، رسوم مفيدة، جدول وتفصيل وتصدير | DashboardTemplate/AppPageBody؛ chart contract مقترح |
| Module overview | مجموعات مسارات حقيقية وبطاقات وصفية | AppModuleOverviewTemplate؛ لا KPIs وهمية |
| Wizard | stepper، هدف الخطوة، حقول، رجوع/التالي/إنهاء | WizardScaffold؛ resume إن دعم |
| Transaction dialog | هوية وسياق، حقول، ملخص، footer ثابت | showTransactionDialog/EntityEditor؛ pending recovery |
| POS workspace (تخصص composite) | بحث ومسح ونتائج، سلة، إجمالي ودفع، سياق وردية | PosLayout؛ لا تعميمه قبل دراسة مستهلكين |
| Workspace (اقتراح تركيب لا نوع معتمد) | هوية ثابتة، تبويبات مستقلة، محتوى scoped | DetailPageTemplate + tabs أولاً؛ لا shell جديد بلا مبرر |

## مخططات نصية مرجعية
### قائمة
    [Breadcrumb] [Title]                  [Create]
    [KPI 1] [KPI 2] [KPI 3] [KPI 4]
    [Search........] [Filters] [Sort] [View]
    [Active filter chips]                 [Clear]
    [Identity | Status | Value | Actions]
    [Rows / cards ...]
    [Count]                               [Pagination]
حالات: skeleton يطابق العرض، refresh يحفظ المحتوى المصرح، empty مختلف عن no-results، error retry، count unavailable مختلف عن صفر. search/filter قبل paging، tie-break ثابت. bulk/duplicate/export فقط إذا مفيدة ومصرحة. مثال: المخزون.

### تفاصيل ومحرر
    [Parent / Record] [Status]             [Actions]
    [Identity] [Amount + currency]
    [Main fields / sections]    [History / attachments]
    [Related tabs when useful]
    Editor: [Section] [Fields] [Validation]
            [Unsaved / conflict notice]
            [Cancel] [Save]
الهاتف ينقل الجانب أسفل الأساسي. حفظ واحد، focus أول خطأ، لا تغيير صامت لقيمة default، حراسة التنقل. التفاصيل ليست محرراً دائماً. مثال: موظف أو طرف.

### مستند مركب / POS
    [Document # / Draft / Posted] [Branch]
    [Party] [Date] [Source -> Destination]
    [Search / scan / add line]
    [Item | Qty | Unit | Price | Tax | Total]
    [Validation / stock availability]
    [Totals by currency / balance] [Allowed action]
POS: سطح نتائج وسلة جنباً إلى جنب عند اتساع pane؛ هاتف ينتقل بينهما دون فقد السلة. حالات draft/posted/reversed/pending بحسب العقد لا افتراضاً. منع تعديل posted مباشرة، retry بمعرف طلب، print بعد تأكيد العملية. مثال: تحويل وجرد وفاتورة.

### شجرة
    [Title] [Add root] [Summary]
    [Search] [Type] [Status] [Expand / Collapse]
    [Root]
      [Child] [Balance] [Actions]
        [Leaf]
    [Selected path / details]
تحميل أبناء scoped عند الحاجة؛ لا اعتبار denied فارغاً؛ حفظ expanded وdeep link؛ keyboard arrows وvirtualization بعد القياس. مثال: دليل الحسابات.

### تقرير / Dashboard
    [Title] [Branch] [Period] [Currency] [Refresh]
    [Metric] [Metric] [Metric] [Metric]
    [Trend chart]              [Breakdown]
    [Drill-down table]         [Export]
لكل مؤشر تعريف ومصدر وفترة ونطاق ووحدة؛ الرسم ليس إلزامياً إذا الجدول أوضح. حالات مستقلة للبطاقات، as-of واضح، export بنفس query والصلاحية. لا جمع عملات مختلفة.

### إعدادات / Wizard / عملية قصيرة
Settings: [Scope] [Effective value + source] [Section fields] [Save / Reset if supported].
Wizard: [Step 1..N] [Step fields] [Errors] [Back / Next / Finish]؛ side effect نهائي واحد إلا عقد صريح.
Transaction: [Identity + remaining] [Amount/currency/account/date] [Summary] [Cancel / Confirm]؛ single scroll وfooter ثابت حسب المعيار؛ timeout غير محسوم لا يعني failure نهائي.

## قدرات مشتركة قابلة للدراسة
| القدرة | العقد المطلوب | منع التكرار |
|---|---|---|
| Lookup | ID/label، rehydrate، query/paging/scope، inactive، retry | fromSource الحالي، adapter عند مالك الكيان |
| Query | filters/sort/page/scope/revision | مصدر واحد للصفوف والإحصاءات، cancel stale |
| State | initial/refresh/empty/no-results/denied/error/partial | لا spinner متعدد أو صفر وهمي |
| Editor | dirty/busy/validation/conflict/pending | EntityEditor وguard الحاليان أولاً |
| Money | native/snapshot/FX/rounding/currency | Money وAppMoneyDisplayBatch |
| Navigation | parent/return/deep link/scope | route constants وbreadcrumb؛ لا stack حوارات بلا سبب |
| Audit/export/print | authorized scope، snapshot، status | adapter موحد إن ثبتت الحاجة |
| Accessibility | focus، keyboard، semantics، contrast، RTL | اختبار لكل نوع |
| Offline/recovery | stale indicator، منع posting غير مضمون، retry ID | لا وعد offline مالي دون عقد |
| Preferences | effective scope، persistence، reset | لا إعدادات متناثرة أو إخفاء يغير الصلاحية |

## تطور القالب
V0 جرد APIs الفعلية؛ V1 توحيد الاستخدام دون API جديد؛ V2 سد فجوة مثبتة بتغيير إضافي واختبارات؛ V3 ترحيل مستهلكين تدريجياً؛ V4 قياس وتقاعد API بعد موافقة. لكل تغيير مثالين حقيقيين أو مبرر معماري قوي، compatibility وrollback. هذه مخططات نصية لا تصميم بصري مختبر، ولا تغيّر الوصفات الحالية.
