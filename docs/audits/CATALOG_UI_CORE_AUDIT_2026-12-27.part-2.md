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
