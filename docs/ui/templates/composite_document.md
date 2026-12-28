# بطاقة قالب المستند المركب — V1 (تركيب Core الحالي)

[الوصفة الحاكمة](../recipes/composite_document.md) · [عقد البيانات](../screen_data_contract.md) · [شجرة النوع](../screen_type_decision.md).

**متى يستخدم؟** لمستند واحد تملكه الميزة: هوية، سياق، بنود، إجماليات عند انطباقها، lifecycle. فهرس المستندات مستقل ويظل CRUD/Read-only. POS تخصص موثق عبر PosLayout فقط. الشاشة ليست جدول CRUD ولا محرراً لكل الكيانات؛ لا قالب Core جديد في V1.

## الهدف والتدفق

المستخدم يحدد/يفتح مرجع المستند المسموح، يرى ما سيغيره، يدخل الحقول والبنود ويصححها، يراجع أثر العملية، يحفظ أو يرحّل إذا كان العقد يدعم ذلك. عند الخطأ يبقى مدخله المصرح ولا يتكرر الأثر المالي. عند قراءة مستند مرحّل تظهر النسخة المعتمدة دون محرر.

## layout مقترح (اتجاه القراءة المنطقي)

```text
Desktop                                  Phone / pane ضيق
[breadcrumb / Title / number / status]   [Title / status + breadcrumb]
[Reference] | [Context fields]           [Reference expandable]
[Source     |  Lines: identity]          [Context fields]
 details]   |  available / qty           [Lines: identity / available / qty]
[scroll content...................]      [scroll content...................]
[Summary currency / qty / total]         [Summary wraps]
[Cancel         Primary allowed action]  [Cancel / Primary action]
```

| المنطقة | Core فعلي | الالتزام |
|---|---|---|
| Header وcontent | AppPageHeader + AppPageBody أو FormPageTemplate للمحرر المحروس | هوية ورقم وحالة/نطاق، مسار رجوع؛ لا تكرار عنوان |
| سياق وحقول | AppPageSection، AppFieldShell، CoreEntityPickerField، AppTextField | فقط حقول العقد؛ default مبرر، صلاحية قبل الاختيار |
| مصدر مرجعي | AppCard + AppCollapsible على الضيق | تفاصيل المصدر المصرح، expandable؛ لا تخفِ رقماً يحتاجه المستخدم عند الإدخال |
| بنود | AppDataTable عندما تناسب كثافة البيانات أو renderer خاص بالميزة | stable ID، اسم/variant، الكمية والوحدة والسعر والسقف المتاح حسب العقد؛ تحقق عند الحقل |
| حالة | InlineBanner / AppPageState / DetailPageTemplate؛ الرسائل عبر AppKey | فرق الفشل/الصلاحية والفراغ والتعارض؛ لا قيم وهمية |
| footer | FormPageTemplate.footerSummary + StickySummaryBar + FormActionBar | إجماليات معلّمة: estimate vs posted؛ إجراء رئيسي واحد وحراسة dirty/busy |
| قراءة | DetailPageTemplate + AppPageSection | snapshots المعتمدة؛ إجراءات مرتبطة بالحالة والصلاحية |

اعتمد قيود الـpane الفعلي وScreenEngine.documentSplitBreakpoint من Core لمرجع جانبي؛ لا عرض hardcoded. الهاتف يكدّس المرجع والحقول والبنود في scroll واحد، والـfooter لا يغطي الحقل. استخدم اتجاه Flutter والتوكنز، لا نظام ألوان/مسافات جديد.

## عقد البيانات والحالات

- Domain كيان المستند والـdraft والـquery/lifecycle؛ Data يقرأ ويحوّل ويربط RPC مع DI. اتبع عقد البيانات الحاكم؛ لا حساب مالي في widget.
- local preview تقديري فقط؛ الإجمالي بعد الترحيل من الـsnapshot. المال عبر Money وAppMoneyDisplayBatch/AppBatchedMoneyText.resolved في التاريخ. لا جمع عملات.
- loading/refresh، empty/no-results، denied/not-found، error/partial، dirty/validation/busy، pending/conflict حسب العقد. لا يساوي timeout فشلاً مثبتاً. لا تفقد مسودة عند تحديث صلاحية مكافئ؛ امسح المحتوى عند فقد نطاقه.
- أفعال save/post/refund/reverse/print حسب الحالة والصلاحية الفعلية فقط؛ confirmation للعمل غير القابل للعكس، لا زر غير مدعوم. لا تختصر validate/authorize/reconcile في UI.

## مراجعة ui-ux-pro-max وlayout architect

استُخدمت نسخة المشروع [ui-ux-pro-max](../../../.agents/skills/ui-ux-pro-max/SKILL.md) 2.15.0 و[screen-layout-architect](../../../.agents/skills/screen-layout-architect/SKILL.md) و[screen-ux-review](../../../.agents/skills/screen-ux-review/SKILL.md).
مراجعها النصية: Flutter rows 13 (constraints), 25 (loading/error), 37 (validation), 43/44 (semantics/text scaling)؛ UX rows 28/32/33/35/36/37 (focus, busy, inline error, confirmation, contrast, status not color-only). التطبيق يستخدم Core الموجود (Flutter CI 3.38.1؛ reference advisory أُعد لنسخة أحدث فلا نستورد API دون فحص). لا فرض مكوّن web/React أو قياسات البكسل المذكورة بالمصدر.

| مخطط | فائدة | قرار |
|---|---|---|
| A: مرجع قابل للطي + بنود في scroll واحد + footer ثابت | استمرارية الإدخال والقراءة على الهاتف | الافتراضي؛ إعادة استخدام FormPageTemplate |
| B: pane جانبي ثابت حتى على الهاتف أو tabs منفصلة | قد يسهل المقارنة على سطح واسع، لكنه يخفي بعض السياق على الضيق | لا على الهاتف؛ split فقط عند اتساع pane الحقيقي |
| C: Core document shell جديد | اختصار محتمل لتكرار التركيب | غير معتمد؛ لا إنشاء قبل إثبات فجوة ومستهلك ثانٍ وقرار المالك |

## Pilot: مرتجع الشراء

[ReturnDocumentPage](../../../lib/app/features/purchasing/returns/presentation/pages/return_document_page.dart) و[ReturnEditorFields](../../../lib/app/features/purchasing/returns/presentation/widgets/return_editor_fields.dart) يستخدمان FormPageTemplate وStickySummaryBar ومرجع الفاتورة القابل للطي فعلاً. [ReturnDraft](../../../lib/app/features/purchasing/returns/domain/return_draft.dart) يتحقق من الكميات والسبب؛ [ReturnEditorCubit](../../../lib/app/features/purchasing/returns/presentation/return_editor_cubit.dart) يملك action/disabledReason وحالات الاسترداد. النطاق: المخزن المصرح من الفاتورة، supplier credit أو cash refund حسب الصلاحية، ترحيل/استئناف مع blocking discount. لا تعديل SQL أو عقد المحاسبة.

**مسار المستخدم:** اختيار فاتورة مرحّلة ← مستودع وتسوية وسبب ← إدخال variant والكمية ← مراجعة تقدير وsave draft ← الإجراء الذي تسمح به حالة المستند. المرجع يعرض المشتَرى/المرتجَع/المتاح، لكن عند طيه على الهاتف كان سقف الكمية يختفي بينما حقل الكمية ظاهر. التوصية القابلة للعكس: إظهار المتاح من الفاتورة مع تكلفة الوحدة بجوار الإدخال داخل البند (لا ادعاء أنه رصيد مخزون المستودع). باقي التحقق يبقى في Domain/Cubit والخادم.

| قبول pilot | وسيلة |
|---|---|
| قيمة المتاح ظاهرة بجوار كل حقل حتى عند طي المرجع؛ وحدة التكلفة باقية | اختبار المصفوفة [return_layout_test.dart](../../../test/features/purchasing/returns/return_layout_test.dart) |
| footer واحد، scroll واحد، عدم overflow، 360/600/900/1200 RTL/LTR فاتح/داكن | نفس الاختبار؛ تحقق CI الفعلي يسجل في مهمة الإصلاح |
| عدم تغيير سلوك save/post/refund، الصلاحيات والتعافي | اختبارات editor/repository/route القائمة |
| النص الكبير/accessibility/keyboard على أجهزة فعلية ومراجعة لقطة | غير مثبت بمجرد widget tests؛ يسجل في حالة التحقق |
| اعتماد تعميم API جديد أو تعديل قواعد أعمال | ليس في هذا pilot؛ طلب منفصل إذا ثبتت فجوة |

هذه البطاقة مرجع تنفيذ قابل للمراجعة فوق APIs الحالية، لا الادعاء أن جميع المستندات صارت موحّدة أو أن معاينة بصرية فعلية أُجريت. مراحل 3B/3C توثّق بقية الأنواع منفصلة.
