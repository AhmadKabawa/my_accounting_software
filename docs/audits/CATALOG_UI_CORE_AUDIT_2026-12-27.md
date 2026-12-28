# تدقيق UI/Core وClean Architecture — Catalog

- **تاريخ الفحص والتوثيق:** 2026-12-27
- **المستودع:** `AhmadKabawa/my_accounting_software`
- **الفرع المرجعي وقت الفحص:** `docs/audit-pricing-parties-2026-12-27`
- **Commit المرجعي:** `f5e7b369758289a22fa6f8be5315146f117c2f53`
- **Commit الأساس الذي أشار إليه تقرير Pricing & Parties:** `56f4de0e3380e323e059684b2817c32b7b24a958`
- **نوع العمل:** Static Source Review وتوثيق فقط. لم تُعدّل ملفات التطبيق أو قواعد البيانات أو عقود Backend، ولم تُشغّل Flutter أو الاختبارات أو CI.

> يميز التقرير بين ما تؤكده الملفات والاختبارات والـ registries، وبين الاستنتاجات التصميمية وما يحتاج اختباراً تشغيلياً. وجود اختبار معماري يثبت وجود حارس/عقد في المصدر، لكنه لا يعني أن الاختبار شُغّل في هذا التدقيق.

## 1. نطاق الفحص

### داخل النطاق

1. **Catalog Hub:** صفحة الوحدة، مجموعات التنقل، البحث وبطاقات المناطق.
2. **الكيانات المرجعية:** المنتجات، أنواع المنتجات، التصنيفات، الماركات، الوسوم، الألوان، المقاسات وأنظمة المقاسات، الوحدات، المواسم، الخامات والمواد، البلدان، الفئات العمرية، الرياضات، تعليمات العناية، مجموعات الخيارات والسمات والمجموعات.
3. **Product workspace:** قائمة المنتجات، إنشاء المنتج ومعالج الإعداد السريع، صفحة تفاصيل المنتج، المراحل/التبويبات، المتغيرات، السمات، الألوان، المقاسات، الباركود، الصور، وحدات البيع، التسعير والطباعة.
4. **Shared Catalog:** Product Line وrollups، Variant Scope، lookup pickers، سياق المنتج، المهام ولوحات العمل.
5. **Core & Architecture:** CRUD engine، Entity Picker، قوالب الصفحات والمحررات، سجل الشاشات والاستثناءات، اختبارات حدود الميزات والمعمارية.
6. **Tests inventory:** جرد ملفات اختبارات Catalog واختبارات Architecture ذات الصلة من شجرة المستودع.

### خارج النطاق

- لم تتم مراجعة كل سطر في جميع ملفات Catalog البالغ عددها الكبير مراجعة يدوية؛ الفحص التفصيلي ركز على الشاشات والقوالب والعقود المعمارية والملفات المشار إليها في الاختبارات والاستثناءات.
- لم يتم تشغيل التطبيق أو التحقق البصري الحي على Desktop/Mobile أو RTL/LTR.
- لم يتم استدعاء Supabase/RPC أو فحص RLS أو migrations المنشورة أو بيانات فعلية.
- لم يتم تشغيل الاختبارات، format، analyze، build أو CI.
- لم يتم إجراء تعديل على كود التطبيق أو Core أو Backend.

## 2. بنية Catalog وحجمها

يحتوي `lib/app/features/catalog/` على المجالات التالية بحسب شجرة الملفات عند Commit المرجعي:

| المجال | عدد الملفات التقريبي في الشجرة |
|---|---:|
| Products | 774 |
| Size Systems | 152 |
| Product Types | 88 |
| Brands | 75 |
| Colors | 73 |
| Sports | 67 |
| Categories | 66 |
| Option Sets | 66 |
| Tags | 65 |
| Attributes | 64 |
| Units | 57 |
| Collections | 52 |
| Materials | 48 |
| Fabric Types | 48 |
| Age Groups | 47 |
| Care Instructions | 47 |
| Seasons | 48 |
| Countries | 34 |
| Shared | 64 |
| **اختبارات Catalog** | **305 ملف اختبار** |

الأعداد جرد ملفات من الشجرة وليست قياساً لعدد الشاشات أو جودة التنفيذ.

## 3. خريطة الشاشات والقوالب

المصدر المرجعي للتصنيف هو `docs/ui/screen_registry.md`.

| الشاشة / المساحة | القالب أو النمط المسجل | الحكم |
|---|---|---|
| Catalog Hub | `AppModuleOverviewTemplate` | مطابق للتصنيف |
| قوائم الكيانات المرجعية | `CrudListScreen + CrudListConfig + CrudDataSection` | النمط القياسي المسجل |
| Products list | `CrudListScreen` مع table/cards/grid وquery filters | مطابق للنمط |
| Product Types list | CRUD engine | مطابق للنمط |
| Product Type Details | `AppPageBody + AppPageHeader + AppTabs` وحالات خاصة | استثناء مسجل: missing-operational-template |
| Product Details | Product Workspace منسق عبر Runtime وPageBuilder وStages | استثناء مبرر وظيفياً، مع دين قالب تشغيلي مسجل |
| Product Wizard | Wizard workflow | نمط مخصص مناسب لإنشاء تدريجي |
| Product Quick Setup | `FormPageTemplate` ضمن خطوة الإعداد الأخيرة | نمط مسجل |
| Product Task Screen | لوحات مهام خاصة | استثناء مسجل لنمط التفاصيل |
| جداول العلاقات داخل Product Type/Product Details | Embedded / parent-scoped | ليست شاشات CRUD مستقلة |

القوائم المرجعية التي يسجلها Screen Registry كقوائم CRUD قياسية تشمل: Age Groups، Attributes، Brands، Care Instructions، Categories، Collections، Colors، Countries، Fabric Types، Genders، Materials، Option Sets، Product Types، Products، Seasons، Size Groups، Sizes، Size Systems، Sports، Tags، Units.

**ملاحظة:** وصف الشاشة بأنها «مطابقة للتصنيف» يعني أن نمطها المسجل متوافق مع نوع الشاشة. لا يعني أن كل قدراتها أو كل سلوك Backend قد تم اختباره عملياً في هذا التدقيق.

## 4. النتائج والملاحظات المؤكدة من المصدر

### CAT-01 — Product Details لا يستخدم DetailPageTemplate

- **الملف:** `lib/app/features/catalog/products/details/shell/presentation/pages/product_details_page.dart`
- **التركيب:** الصفحة تفوض بناء المساحة إلى `ProductDetailsPageBuilder` وتستخدم `ProductDetailsRuntime` و`ProductDetailsStatusSync` و`ProductDetailsDirtyTracker` و`ProductDetailsUnsavedChangesHandler`.
- **الدليل التشغيلي في الكود:** إدارة مسودات متعددة، dirty tracking، حارس مغادرة الصفحة، حفظ منسق، معالجة تعارضات، تحديث الملخص، ومراحل المنتج.
- **الواجهة:** `ProductDetailsPageContent` تعرض مراحل ثابتة على Desktop، إعدادات/تبويبات، محتوى مخصصاً، شريط حفظ ثابتاً ومعاينة جانبية.
- **الحكم:** الاستثناء مفهوم؛ هذه مساحة عمل للمنتج وليست صفحة تفاصيل بسيطة لكيان ذي حقول ثابتة. لكن Screen Exceptions يسجل `missing-operational-template` إلى أن يستطيع DetailPageTemplate دعم anchors وpreview workflows.
- **التوصية:** لا تُجبر الصفحة على DetailPageTemplate بصورته الحالية. ادرس استخراج قدرات Core المطلوبة (anchors، pinned navigation، preview rail، save lifecycle) إلى واجهات عامة ثم قيّم نقل ما يمكن نقله دون كسر تجربة Workspace.
- **الأولوية:** متوسطة؛ قرار تصميم Core قبل أي إعادة كتابة للصفحة.

### CAT-02 — Product Type Details خارج قالب التفاصيل التشغيلي

- **الملف:** `lib/app/features/catalog/product_types/presentation/pages/product_type_details_screen.dart`
- **الدليل:** يستخدم `AppPageBody` و`AppPageHeader`، وحالات Loading/Failure/Loaded، و`AppTabs` لأقسام Size Groups وAttributes وOption Sets وCare Instructions.
- **الحكم:** استثناء مسجل في `docs/ui/screen_exceptions.md` بسبب `missing-operational-template`.
- **التوصية:** تقييم ملاءمة `DetailPageTemplate` مع دعم أقسام العلاقات والتبويبات وأفعال التحرير. إذا كانت قدرات القالب لا تغطي احتياج الصفحة، وسّع Core أولاً بدلاً من بناء قالب محلي آخر. لا تنقل الصفحة لمجرد توحيد شكلي.
- **الأولوية:** متوسطة.

### CAT-03 — دين دورة حياة محررات المنتج المخصصة

- **الملفات المسجلة في `test/architecture/crud_exceptions.dart`:**
  - `products/details/colors/presentation/sections/product_color_editor_dialog.dart`
  - `products/details/pricing/presentation/dialogs/product_market_cost_form.dart`
  - `products/details/pricing/presentation/dialogs/product_price_form.dart`
  - `products/details/pricing/presentation/dialogs/product_pricing_cost_dialog.dart`
- **الدليل:** هذه الملفات مدرجة كـ temporary debt مع خطة مراجعة/ترحيل إلى دورة حياة المحرر المشترك.
- **الحكم:** دين مسجل، وليس استنتاجاً من اسم الملف فقط.
- **التوصية:** مراجعة كل محرر مقابل `EntityEditor` / `EntityEditorConfig` وواجهات Core الحالية. احتفظ بالحقول والسياسات الخاصة بالمنتج داخل Feature، وانقل دورة الحياة العامة (dirty/save/error/validation/close) إلى Core عند ملاءمتها. لا تدمج الحوارات المركبة أو المعاينات للقراءة فقط قسراً في محرر CRUD.
- **الأولوية:** متوسطة-عالية.

### CAT-04 — استخدامات Entity Dropdown القديمة لاختيار كيانات مرجعية

- **الملفات المسجلة ضمن `deprecatedExceptions`:**
  - `products/details/pricing/presentation/dialogs/product_market_cost_form.dart` — اختيار العملة.
  - `products/details/pricing/presentation/dialogs/product_price_form.dart` — اختيار العملة.
  - `size_systems/groups/presentation/widgets/size_group_editor_fields.dart` — اختيار الجنس.
- **المعيار:** `CoreEntityPickerField` من خلال حد المنتقي المشترك.
- **الحكم:** دين توافق/ترحيل مؤكد في سجل الاستثناءات.
- **التوصية:** ترحيل هذه الحقول إلى `CoreEntityPickerField` مع الحفاظ على query/permission/loading/error/empty semantics، وعدم الاكتفاء بتبديل الواجهة إذا كان مصدر البيانات أو عقد الاختيار مختلفاً.
- **الأولوية:** متوسطة.

### CAT-05 — خيارات hide-delete القديمة في Attributes وCategories

- **الملفات:** 
  - `attributes/presentation/attributes_list_config.dart`
  - `categories/presentation/categories_list_config.dart`
- **الدليل:** مدرجة في `deprecatedExceptions` تحت detector: `hide_delete`.
- **الحكم:** استخدام خيار قديم يحتاج التحول إلى عقد `canDelete` وسبب مترجم/واضح للمستخدم.
- **التوصية:** تحديد سياسة الحذف لكل كيان بوضوح (صلاحية، ارتباطات، أو منع حذف) ثم تمرير capability والسبب إلى CRUD engine. لا تُظهر إجراء حذف معطلاً بلا تفسير، ولا تستبدل المنع بإخفاء غير موثق.
- **الأولوية:** متوسطة.

### CAT-06 — حدود ملكية Product Details محمية باختبارات Architecture

- **الاختبار:** `test/architecture/catalog_details_boundaries_test.dart`.
- **ما يفرضه:** يمنع استيراد تنفيذات sibling detail owners، ويقصر التواصل بين أقسام تفاصيل المنتج على العقود المشتركة المسموحة. كما يحدد استثناءات ضيقة لمدخلات picker وWizard وبعض shared contracts.
- **الحكم:** اتجاه معماري جيد ومقصود، ويجب الحفاظ على allow-list الدقيقة وعدم توسيعها لتسهيل الاستيراد بين الأقسام.
- **التوصية:** أي مشاركة جديدة بين Pricing/Colors/Variants/Barcodes/Attributes داخل تفاصيل المنتج تمر عبر `details/shared` أو عقد Core محايد، لا عبر استيراد تنفيذ قسم شقيق.
- **الأولوية:** مستمر — حارس معماري.

### CAT-07 — Product Line يعتمد Rollups مغلقة ولا يحمل تفاصيل المتغيرات لكل صف

- **الاختبار:** `test/architecture/product_line_contract_test.dart`.
- **الدليل في الاختبار:** يفرض ألا يستدعي `ProductLine` أو `ProductsListCubit` سياق `ProductContextRepository` عند بناء الصفوف المغلقة، وأن تستخدم القائمة `loadRollups`.
- **العقد الموثق:** `docs/ui/product_line.md` يحدد أن التفاصيل تُحمّل عند التوسيع وبحسب الصلاحية، وأن Null يعني قيمة غير معروفة، وأن المقاييس/العملات تبقى منفصلة.
- **الحكم:** هذا فصل جيد بين rollup القائمة والتفاصيل المؤجلة، وليس نقصاً ينبغي «إصلاحه» بتحميل جميع SKUs مسبقاً.
- **التوصية:** حافظ على التحميل الكسول والـ request budget، ولا تعِد بناء الإجماليات من صفوف SKU خام أو تعرض مجموعاً يوحي باكتمال بيانات غير متاحة.
- **الأولوية:** مستمر — حارس معماري/أداء.

### CAT-08 — حدود لوحات عمل المنتج والعمليات المشتركة

- **الاختبار:** `test/architecture/product_work_panel_boundaries_test.dart`.
- **الدليل:** يفرض ملكية endpoints الخاصة بالتكلفة داخل Feature costs، ويمنع OverlayPortal وshowModalBottomSheet داخل تفاصيل المنتج، ويمنع استخدام AppChipSelect في أسطح الفلاتر.
- **الحكم:** قيود مقصودة لتوحيد تدفق overlays والفلاتر وملكية بيانات التكلفة.
- **التوصية:** لا تجعل Catalog ينفذ endpoints للتكلفة مباشرة ولا تنشئ overlays محلية. مرر العمليات عبر Work Panel/Core والعقود المخصصة لها.
- **الأولوية:** مستمر — حارس معماري.

### CAT-09 — سياسة منتقي الكيانات موحدة على مستوى التطبيق

- **الاختبار:** `test/architecture/lookup_picker_template_guard_test.dart`.
- **الدليل:** يفرض أن Catalog wrapper `CatalogEntityPickerField` يستخدم `CoreEntityPickerField.fromSource`، وأن Core façade وحده يملك الاستدعاء المباشر لـ `AppEntityPicker`.
- **الاختبار:** `legacy_lookup_wrapper_usage_test.dart` يمنع عودة أسماء وواجهات picker قديمة مثل LookupMultiPicker وLookupSinglePicker وAppLookupPicker.
- **الحكم:** حد مركزي واضح؛ يجب ألا تنشئ الميزات wrappers بديلة.
- **التوصية:** أي picker جديد يمر عبر Core picker façade، ويُسجل source/permission/query contract في الطبقة المالكة للبيانات.
- **الأولوية:** مستمر — حارس معماري.

### CAT-10 — قوائم Catalog القياسية مسجلة على CRUD Engine

- **المصدر:** `docs/ui/screen_registry.md` و`docs/ui/new_crud_feature_recipe.md`.
- **الدليل:** الشاشات المسجلة كقوائم كيانات تقليدية تعتمد `CrudListScreen` و`CrudListConfig`، بينما Products list تضيف عروض table/cards/grid وفلاتر وإحصاءات واختياراً جماعياً ضمن config.
- **الحكم:** لا يظهر في سجل الشاشات استثناء لقوائم Catalog المسطحة؛ الاستثناءات المعروفة تخص تفاصيل المنتج/نوع المنتج أو أجزاء embedded، لا قوائم CRUD القياسية.
- **التوصية:** أي قائمة Catalog جديدة يجب أن تبدأ من CRUD engine. لا تنشئ ListPageTemplate/AppDataView مخصصاً ولا تكرر paging/filter/selection/state composition في Feature.
- **الأولوية:** مستمر — معيار تطوير.

### CAT-11 — استثناءات المحررات المركبة لا تعني أن كل محرر مخصص صحيح

- **المصدر:** `test/architecture/crud_exceptions.dart`.
- **الملاحظات:** توجد استثناءات مركبة معقولة مثل Barcode Factory Dialog وProduct Color Composer، كما توجد استثناءات دين لمحررات اللون والسعر والتكلفة.
- **الحكم:** يجب التمييز بين workflow مركب أو preview لا يملك lifecycle لكيان مستقل، وبين محرر كيان يكرر save/dirty/error lifecycle.
- **التوصية:** صنّف كل محرر حسب وظيفته قبل التوحيد: Entity Editor، Composite Workflow، Read-only Log، أو Preview. لا تضع كل Dialog في قالب واحد.
- **الأولوية:** متوسطة.

## 5. نقاط قوة معمارية ينبغي الحفاظ عليها

1. Catalog Hub يستخدم `AppModuleOverviewTemplate` ويترك تعريف مجموعات الوجهات وبطاقاتها في Feature.
2. قوائم الكيانات المرجعية تتبع CRUD engine وفق Screen Registry.
3. Product Details مقسّم إلى owners داخل `details/` مع عقود مشتركة وحدود تمنع استيراد تنفيذ قسم شقيق.
4. Product Line يفرق بين بيانات rollup المختصرة وتفاصيل variant المحملة عند الطلب.
5. Lookup Picker له حد Core واضح، مع اختبارات تمنع الرجوع إلى APIs القديمة.
6. الاستثناءات مسجلة مركزياً مع detector وسبب وخطة إزالة بدلاً من تجاوز صامت للمعايير.
7. توجد مجموعة واسعة من اختبارات Catalog، تشمل القوائم، المحررات، المتغيرات، التسعير، الباركود، الصور، الطباعة، التوجيه، responsive behavior وعقود البيانات.

## 6. قرارات لا ينبغي اتخاذها أثناء الإصلاح

- لا تحوّل Product Details إلى DetailPageTemplate قبل أن يدعم Core فعلياً المراحل، anchors، preview rail، dirty tracking والحفظ المنسق.
- لا تحوّل Product Type Details إلى قالب تفاصيل عادي إذا كان ذلك سيزيل أقسام العلاقات أو التحميل عند اختيار التبويب.
- لا تحمل بيانات كل المتغيرات مسبقاً من أجل تبسيط Product Line؛ التوسع lazy جزء من العقد.
- لا تنقل تكلفة المنتج إلى Catalog ownership إذا كان العقد المعماري يحدد Feature costs كمالك endpoints.
- لا تحوّل كل Dialog إلى EntityEditor؛ معاينة التأثير، سجل التكلفة، ومحررات العمليات المركبة لها lifecycle مختلف.
- لا توسع allow-list في اختبارات الحدود إلا مع عقد مشترك واضح ومبرر موثق.

## 7. أولويات المعالجة المقترحة

| الأولوية | البنود | الإجراء |
|---|---|---|
| P1 — متوسطة-عالية | CAT-03 | توحيد دورة حياة محررات السعر/التكلفة/لون المنتج حيث ينطبق EntityEditor |
| P2 — متوسطة | CAT-04، CAT-05 | إزالة استخدامات picker وhide-delete القديمة |
| P2 — متوسطة | CAT-02 | دراسة ترقية Product Type Details بعد تحديد فجوات DetailPageTemplate |
| P2 — متوسطة | CAT-01 | دراسة قدرات Core المطلوبة لـ Product Workspace دون فرض قالب غير مناسب |
| P3 — مستمرة | CAT-06 إلى CAT-10 | الإبقاء على حراس الحدود وProduct Line وPicker وCRUD Engine |
| P3 — مستمرة | CAT-11 | مراجعة الاستثناءات دورياً وتقاعد ما تم إصلاحه |

هذه أولويات توثيقية مقترحة، وليست حكماً على أثر الأعطال في الإنتاج؛ لم يجر اختبار تشغيلي ضمن هذا التقرير.

## 8. خطة تحقق قبل التنفيذ

- [ ] تشغيل اختبارات Architecture ذات الصلة: catalog_details_boundaries، product_line_contract، product_work_panel_boundaries، lookup_picker_template_guard، legacy_lookup_wrapper_usage، crud_screens_use_engine.
- [ ] تشغيل اختبارات المحررات المحددة في exceptions، والتأكد من dirty/save/error/permission/close behavior قبل وبعد الترحيل.
- [ ] التحقق من Attributes وCategories بعد استبدال hide-delete بعقد canDelete وسبب مترجم.
- [ ] التحقق من اختيار العملة والجنس عبر CoreEntityPickerField، بما يشمل البحث والتحميل والفشل وإعادة المحاولة.
- [ ] التحقق من Product Details على Desktop وTablet وMobile، RTL/LTR، مع حالات unsaved changes/conflict/read-only/permission.
- [ ] التحقق من Product Type Details عند تبديل التبويبات، فشل تحميل قسم، retry، وتعديل بيانات النوع.
- [ ] قياس request budget لـ Product Line: الصف المغلق، فتح التوسيع، تبديل measure، وإغلاق/إعادة فتح اللوحة.
- [ ] فحص عدم وجود تحميل بيانات تكلفة دون صلاحية، وعدم تنفيذ endpoints التكلفة من Catalog.
- [ ] تشغيل format/analyze والاختبارات المتأثرة ثم CI، وتسجيل SHA الفعلي قبل إعلان نجاح التحقق.

## 9. حدود التقرير

- هذا Static Source Review على Commit `f5e7b369758289a22fa6f8be5315146f117c2f53`، وليس إثباتاً بأن جميع المسارات تعمل على Backend الفعلي.
- عدد اختبارات Catalog هو جرد لملفات الاختبار الموجودة في الشجرة، وليس عدد اختبارات ناجحة.
- تم الاستناد إلى سجل الشاشات والاستثناءات واختبارات Architecture والملفات التنفيذية المشار إليها؛ لم تُشغّل الاختبارات ولم يتم فحص الواجهة في المتصفح.
- لم تُغيّر أي ملفات تطبيق أو Core أو Backend. التغيير المقصود في هذا الفرع هو إضافة هذا التقرير فقط.
