# إضافات لملف `docs/implementation/CAT-02 -- Prompts.md`

مبنية على قراءة `vscode` في 2026-12-02 (رأس الفرع وقتها `1753a93`). كل جزء أدناه يحدد **أين يوضع في الملف**. لا شيء هنا يعدّل قراراتك المعتمدة؛ ما هو اختيار مني مدوَّن في «القرارات المضافة» (آخر الملف) وقابل للعكس.
*
---

## القسم A — تعديلات صغيرة على الأقسام الموجودة

**A1 — في §1 (ما وجدته في المستودع):** استبدل عبارة «على أساس أحدث `vscode` (commit `e44757d…`)» بـ «على أساس أحدث `vscode` وقت التنفيذ؛ نفّذ `git fetch` وافتح فرعك من رأسه». الـSHA المكتوب أصبح قديماً.

**A2 — في §1 أضف نقطتين (موجود فعلاً في الكود، والملف لا يذكره):**

- **Lookups موجودة:** `CatalogLookupRepository.getLookup(kind)` و`CatalogLookup(id, name, code)` و`CatalogLookupKind` (productTypes, brands, countries, categories, genders) و`GetCatalogLookupUseCase` داخل `catalog/products` (domain + data). قراءتها كاملة بلا ترقيم ولا بحث خادمي. **P2 يمدّدها ولا يبني بديلاً موازياً ولا مجلد `catalog/shared`.**
- **وحدة الحفظ جاهزة لـB-57:** `ProductDefinitionSaveCommand` تقبل الأقسام الثلاثة عشر وترفض `header.status` و`header.variant_key`، و`ProductDefinitionSaveResult` تحمل كل خرائط الـID و`storageCleanupPaths`، والمصدر البعيد يرسل `p_expected_updated_at` بصيغة ISO UTC. لذلك المنسق في P1 يستعمل `SaveProductDefinitionUseCase` الموجود ولا يضيف command/result/repository ثانياً.

**A3 — جدول §2:** غيّر صف P2 إلى «يعتمد على: P1 (هيكل `pickers` فقط)»، وفي «الموجات» اجعل **الموجة 0 = P1 وحده**، والموجة 1 = P2…P13. السبب: P2 يحتاج مجلد `pickers` ودالة DI وenum المفاتيح التي ينشئها P1، وكلاهما يلمس `key_registry` وDI المنتجات، فتشغيلهما معاً يخلق تعارض دمج بلا فائدة (P2 قصير).

**A4 — اسم الملف:** أعد تسميته إلى `CAT-02_PROMPTS.md` (بلا مسافات ولا `--`). المنفّذون يمررون المسار في سطر أوامر وستفشل الأدوات مع المسافات، وكل إحالات الملف تصبح أبسط.

**A5 — الخطوط (قرار يخصك):** القاعدة 3 تمنع المنفّذين من لمس `pubspec.yaml`، بينما UI Build Spec §3.2 يطلب تضمين IBM Plex Sans Arabic/Mono (غير مضمّنة الآن). إما أن تضيفها أنت قبل الموجة 1، أو تكتب برومتاً صغيراً مستقلاً (P0) يسمح صراحة بـ`pubspec.yaml` و`assets/fonts/`. بدونها تظهر الواجهة بخط النظام.

---

## القسم B — استكمال P1 (يُلحق تحت P1 كاملاً)

### B.1 تصحيحات وإضافات على نص «نفّذ»

1. **المنسق (البند 2):** استبدل «يستعمل use case DEV-03 ولا يكرره» بـ: «يستدعي `SaveProductDefinitionUseCase` الموجود في `catalog/products/domain/use_cases`، ببناء `ProductDefinitionSaveCommand(productId, expectedUpdatedAt, payload)`. `expectedUpdatedAt` هو `DateTime` آخر `updatedAt` مستلم (من قراءة الرأس أو من `ProductDefinitionSaveResult`) يُمرَّر كما هو دون إعادة إنشاء أو تقريب؛ طبقة البيانات تحوّله. ممنوع إنشاء command/result/repository ثانٍ.»
2. **`ProductBlockSpec`:** أضف الحقول `titleKey` و`descriptionKey` و`badgeKey?` (AppKey) و`anchorId` (String ثابت) و`stage`. السبب: P3 يرسم إطار الكتلة (رقم `codeMono` + عنوان + وصف + شارة «يُحفظ مع تعريف المنتج») ولا يعرف أصحاب الكتل عناوين بعضهم. ازرع في enum كل مجلد مالك مفتاحَي عنوان ووصف لكل كتلة يملكها (نص مؤقت عربي/إنجليزي صادق مثل اسم الكتلة).
3. **المجلدات (البند 1):** أضف مجلد `pickers` (المالك P2؛ `presentation` فقط، مع `domain/data` اختياريين) وملحقاته: enum `PickersKeys` و`registerPickersDi()` بنفس نمط بقية المجلدات.
4. **الصفحات الـplaceholder (البند 5):** ضع `ProductWizardPage` في `details/wizard/presentation/pages/` و`ProductDetailsPage` في `details/shell/presentation/pages/`، وليكن `products_go_routes` يشير إليهما فقط. بهذا يستبدل P3/P4 المحتوى دون لمس ملف المسارات المجمّد.
5. **`ProductDetailsLocation.fromUri`:** `tab` ∈ {basic, colors, sizes, variants, details, review}؛ `section` ∈ {barcodes, images, descriptive, attributes}؛ `section` صالح يفرض `tab=details` حتى لو غاب `tab`؛ `tab` غير صالح ← `basic`؛ `section` غير صالح يُهمل. أضف `copyWith` و`toQuery()`، واختبر ذهاباً وإياباً.
6. **`readOnly/canManage` في `ProductDetailsScope`:** تُشتق من آلية الصلاحيات الموجودة في Core (انظر كيف تقرأها `brands` للتحكم بالإضافة)؛ لا تنشئ خدمة صلاحيات جديدة ولا صلاحية `catalog.view`.
7. **حد الأسطر:** حد 250 سطراً في `ui_quality_gate` ينطبق على pages/widgets/sections/dialogs فقط. لا تقسّم ملفات domain بلا سبب، ولا تضع منطقاً في ملف واجهة لتوفير الأسطر.

### B.2 اختبار الحدود (بدل «يُفرض بالمراجعة»)

أضف `test/architecture/catalog_details_boundaries_test.dart`، بنفس أسلوب اختبارات `test/architecture` الموجودة (مسح ملفات بـ`dart:io`؛ انسخ بنية أحدها). يفشل عند:

- استيراد ملف داخل `products/details/<أ>/` من `products/details/<ب>/` (شقيق) ما لم يكن `<ب>` هو `shared`.
- استيراد أي ملف داخل `products/details/**` من `features/catalog/<ميزة غير products>/**` (brands، colors، categories…).
- استيراد ملف خارج `products/details/**` من `details/<مالك>/**` باستثناء `products/di/` و`products/presentation/routing/` (وهما نقطتا التركيب الوحيدتان).

هذا يحوّل شرط ADR-0004 وقاعدة «لا استيراد بين المجلدات المتجاورة» من مراجعة بشرية إلى بوابة CI، وهو مهم لأن `feature_imports_test` يعدّ `catalog` ميزة واحدة.

### B.3 تعريف الإنجاز (يُضاف قبل «اختبارات»)

P1 لا يُعتبر مكتملاً إلا إذا:

1. CI أخضر (format ثم analyze ثم `flutter test` كاملاً) ولا ملف مولَّد ولا لمس لـ`pubspec`.
2. كل الأسماء في بند 2 موجودة بنفس الأسماء، وكل بلوك من الـ13 + `ProductPreviewColumn` مسجّل مرة واحدة (اختبار يفشل عند التكرار أو النقص).
3. `/catalog/products/new` و`/catalog/products/:id` يفتحان placeholder صادقاً؛ مستخدم القراءة فقط يدخل ولا يرى أزرار كتابة (اختبار الحارس).
4. اختبار الحدود (B.2) أخضر.
5. `CAT-02_UI_CONTRACTS.md` مكتمل (B.4).
6. لا يوجد اختبار أو نص يدّعي تحقق REST/JWT.
7. تقرير PR وفق §3 بند 8، ويتضمن قسماً صريحاً: «ما يحتاجه كل برومت P2…P16 من P1 وأين يجده».

### B.4 محتوى `CAT-02_UI_CONTRACTS.md` المطلوب

- جدول «من يملك ماذا»: كل بلوك ← مجلد ← برومت مالك ← ProductSectionKey الذي ينشره ← StepStatusSlice الذي يملأه.
- دورة حياة القسم بالخطوات: `Scope.ensure(key, factory)` ← تحميل كسول ← `register` في الـRegistry ← `isDirty/validate/buildPayload` ← `onSaved(applied)` ← `discard()`.
- مثال أدنى كامل لقسم تجريبي (في الاختبارات، لا في الكود الإنتاجي) يبيّن كيف يسجّل المنفّذ قسمه وينشر شريحته للـHub.
- كيف تُضاف مفاتيح AppKey في مجلد المالك، وكيف يُركَّب الـbuilder في `ProductBlockSpec`.
- جدول الأخطاء: `Failure ← AppKey` مع `sectionKey/fieldKey` عند معرفتهما، وحالة ERP30 ← `conflict`.

### B.5 توصية اختيارية: تقسيم P1

P1 بحجمه الحالي (30+ نوعاً ومنسق وهيكل 12 مجلداً ومسارات وحارس وتوثيق) كبير على منفّذ بلا مُصرِّف وبحد 8 دورات CI. إن أردت تقليل مخاطره قسّمه إلى: **P1أ** (المجلدات، enums المفاتيح، دوال DI الفارغة، البلوكات placeholder، المسارات والصفحات والحارس، اختبار الحدود) و**P1ب** (النوعان المشتركان في `details/shared` كاملين: Section/Registry/Coordinator/Hub/Scope/Location/Stage + اختباراتها). P2 يبدأ بعد P1أ، وP3 يحتاج الاثنين. النص أعلاه صالح للصيغتين.

---

## القسم C — P2 (يُضاف بعد P1 في §5)

### P2 — Lookups والمنتقيات المشتركة (الخطوة 2)

- **يعتمد:** P1 (هيكل `pickers` فقط). **يتوازى مع:** P3–P13. **يحجب:** P4 (جزئياً: W1/W2 و01.1/01.2)، وP5 وP6 وP9 للمنتقيات.
- **اقرأ:** CAT-02 §11.7 و§11.7.1 (عقد البحث والفلترة والترتيب) و§11.10؛ UI Build Spec §7.3؛ تحليل التنفيذ §11 «تدقيق منتقيات الاختيار»؛ `docs/backend/DATA_MODEL.md` للجداول والأعمدة الفعلية؛ كود: `catalog/products/domain/entities/catalog_lookup.dart`، `domain/repositories/catalog_lookup_repository.dart`، `domain/use_cases/get_catalog_lookup_use_case.dart`، `data/datasources/catalog_lookup_remote_data_source*.dart`، `data/repositories/catalog_lookup_repository_impl.dart`، `core/foundation/quick_create/quick_create_launcher.dart` ومكان تنفيذه في طبقة التركيب، ومكوّنات Core: `SearchableDropdown` و`AppChipSelect` و`SortPanel` و`PostgrestValue`، وأداة debounce التي تستعملها قائمة المنتجات، وCORE_MAP، وكيف تستعمل CAT-01 الـlookups الحالية.
- **الهدف:** طبقة lookups ومنتقيات مشتركة تستهلكها W1/W2 وكتل الأساسي والألوان والمقاسات والوصفي. لا شاشات منتج ولا حفظ ولا بناء كتل.
- **نفّذ:**
  1. **توسعة الـlookup الموجود دون كسره:** أبقِ `getLookup(kind)` و`CatalogLookup` بتوقيعهما (CAT-01 تستهلكهما). أضف بجانبهما: `LookupQuery` (نص بحث، صفحة، حجم، فلاتر مسمّاة، ترتيب)، `LookupPage` (items، total، hasMore)، وطريقة `searchLookup(kind, query) ← Either<Failure, LookupPage>`.
  2. **أنواع إضافية في `CatalogLookupKind`:** أضف دفعة واحدة كل المراجع التي ستحتاجها البرومتات اللاحقة كي لا يلمس أحد الـenum بعدك: `colors`, `units`, `ageGroups`, `seasons`, `collections`, `sports`, `tags`, `materials`, `fabricTypes`, `careInstructions`. **تحقق من أسماء الجداول والأعمدة (`is_active`، `sort_order`، `code`، الاسم البديل) من DATA_MODEL.md، لا تخمّنها**؛ ما لا يوجد عموده لا تفلتر عليه. أنواع المقاسات ومجموعاتها خارج P2 (يملكها P6).
  3. **الخادمي مقابل المحلي:** `brands` و`categories` خادمياً بترقيم وبحث وترتيب ثابت؛ `productTypes` و`genders` و`countries` وبقية المراجع الصغيرة محلياً (تحميل كامل ثم بحث/ترتيب محلي). الترتيب الافتراضي المعلن: `sort_order` ثم الاسم ثم `id`، مع `NULLS LAST` ومعرّف فاصل في الخادمي. لا فرز ولا فلترة محلية على صفحة جزئية من بيانات خادمية.
  4. **البحث:** بالاسم والكود (والاسم البديل إن وُجد عموده). استعمل أدوات Core الموجودة لتهريب `%` و`_` (`PostgrestValue` أو ما تستعمله قائمة المنتجات)؛ لا تكتب تهريباً جديداً. debounce 300ms وآخر طلب يفوز بنفس آلية CAT-01.
  5. **الفلاتر:** سياقية فقط حيث للبيانات قيمة فعلية: الفعّالة فقط افتراضياً؛ وللتصنيفات فلتر الأب إن كان `parent_id` موجوداً في DATA_MODEL. لا فلاتر شكلية. الفلاتر النشطة تظهر كشرائح قابلة للإزالة ولا تسقط عند تغيير البحث.
  6. **`LookupPickerCubit`** (Factory لا Singleton، مثيل لكل منتقٍ): حالات Loading/Content/Empty (لا بيانات) / NoResults (لا نتائج للبحث) / Error + retry / LoadingMore؛ ترقيم يلحق الصفحات؛ **الاختيار المحدد لا يُمحى بتغيير البحث أو الفلتر أو الصفحة.** لا cache عام؛ `refresh()` يعيد القراءة.
  7. **واجهات المنتقي** (في `details/pickers/presentation/widgets/`، كل ملف ≤250 سطراً): `LookupSinglePicker` (فوق `SearchableDropdown`) و`LookupMultiPicker` (ملخص المختار مع إزالة فردية و«مسح الكل»؛ `AppChipSelect` عندما تكون كل الخيارات ظاهرة ومحدودة، وإلا قائمة قابلة للبحث) و`CategorySelectionPicker` (قائمة بحث مسطحة بمسار «أب › ابن» ومتعددة مع **تصنيف أساسي واحد** عبر مفتاح تبديل؛ لا شجرة في v1). كلها: ↑/↓/Enter/Escape، `Semantics`، حد لمس 44، RTL/LTR، لا نصوص حرفية.
  8. **`QuickAddCoordinator`** (في `pickers/`): يحوّل `CatalogLookupKind` إلى استراتيجية من ثلاث: (أ) **launcher**: النوع يطابق قيمة موجودة في `QuickCreateKind` (brand, category, color, country, gender, productType) ← `launch(kind)`؛ ينجح بإرجاع id ← يُحدَّث الـlookup ويُختار العنصر الجديد (مفرد) أو يُضاف للمختارين (متعدد) دون إلغاء السابق. (ب) **route**: المرجع له شاشة مالكة في CAT-07 ← push عبر ملف routes فقط (ADR-0004) ثم `refresh` عند العودة بلا اختيار تلقائي، وصفحة المنتج تبقى في المكدس فتُحفظ حالتها. (ج) **none**: مشتق أو حسابي أو يملكه محرر متخصص (تركيبة اللون، الباركود، SKU، `part_name`، النسب) ← لا زر. جدول التصنيف يتبع §11.7 حرفياً.
  9. **الصلاحية:** زر «+ إضافة» يظهر ويُفعَّل عند `canManage` من `ProductDetailsScope` وكان الكيان يسمح؛ في وضع القراءة يُخفى. إن رفضته القاعدة تُعرض رسالتها المترجمة كما هي. الإخفاء ليس حماية.
  10. **المفاتيح والـDI:** كل نص (بحث، لا بيانات، لا نتائج، تحميل المزيد، إعادة المحاولة، المختارون، مسح الكل، إزالة، إضافة، لا صلاحية، أساسي) في `PickersKeys` عربي وإنجليزي. سجّل كل شيء داخل `registerPickersDi()` فقط. المنتقيات قابلة للاستهلاك من بلوكات المنفّذين الآخرين عبر Barrel واحد `pickers/pickers.dart`.
- **اختبارات:** Repository (بناء الاستعلام: تهريب البحث، Range، الترتيب والفاصل، فلتر الفعّال، تعيين النتائج، فشل ← Failure)؛ Cubit (debounce وآخر طلب يفوز، الترقيم، بقاء المختار عند البحث، Empty مقابل NoResults، Error ثم retry)؛ `QuickAddCoordinator` (المسارات الثلاثة، قفل الصلاحية، الرجوع من route وrefresh)؛ Widget لكل منتقٍ عند 360 و1200 × RTL/LTR × فاتح/داكن مع `tester.takeException()`، ولوحة المفاتيح، وحد اللمس، واسم طويل لا يسبب overflow. اختبار ثبات: CAT-01 تعمل كما هي (التوقيعات القديمة لم تتغير).
- **ممنوع:** إنشاء مجلد `catalog/shared`؛ إضافة قيم لـ`QuickCreateKind` أو launchers جديدة (القرار 8: لا Adapters جديدة قبل اعتماد Step 0)؛ بناء شاشات أو كتل منتج؛ استيراد brands/colors/categories؛ تعديل Core إلا إذا نقص `SearchableDropdown` أو `AppChipSelect` شيء لازم (ويوثَّق في CORE_MAP/CORE_USAGE بقسم مميز وبتوافق رجعي)؛ فرز أو فلترة محلية لصفحة خادمية.

---

## القسم D — P3 (يُضاف بعد P2)

### P3 — إطار الصفحة Shell (الخطوة 3)

- **يعتمد:** P1 (الاثنان معاً إن قسّمته). **يتوازى مع:** P4–P13. **يملك:** `details/shell/` وتركيب عمود المعاينة؛ لا يملك محتوى أي كتلة.
- **اقرأ:** UI Build Spec §7.2 و§7.3 و§9.4 و§9.5 و§10 و§11.1 و§12؛ CAT-02 §11.3 و§11.4 و§11.12؛ تحليل التنفيذ §10 (جدول القرارات المعتمدة)؛ `CAT-02_UI_CONTRACTS.md` الذي سلّمه P1؛ كود: `AppTabs` (وكيف يدعم `dirty` و`selectedIndex`)، `AppPageHeader`، `AppBreadcrumb`، `AppBadge`، `AppSkeleton`، `AppEmptyState`، `InlineBanner`، `showConfirmDialog`، `UnsavedChangesGuard`، قالب صفحات النماذج في Core (`FormPageTemplate` أو ما يقابله)، `ScreenEngine` و`AdaptiveLayout`، وكيف ربطت `brands` صفحتها بالمسار.
- **الهدف:** صفحة تفاصيل المنتج كإطار كامل يعمل بكتل placeholder: رأس، مراحل، تبويبات، تخطيط المعاينة، شريط الحفظ، التعارض، الخروج، وحالات الصفحة، بحيث يركّب كل منفّذ كتلته دون لمس الإطار.
- **نفّذ:**
  1. **`ProductDetailsPage`** (يحلّ محل placeholder P1): يقرأ `productId` من المسار، ينشئ `ProductDetailsScope` ومنسق الحفظ، ويحمّل **ملخص رأس خفيف** `ProductHeaderSummary` (id، name، model_code، status، brand، عدد المتغيرات، `updated_at`) عبر use case جديد داخل `details/shell/{domain,data}` (قراءة فقط، بنفس نمط RepositoryExecutor وExceptionMapper). **الـshell هو المصدر الوحيد لخط الأساس `updated_at`** (`setBaseline`)؛ محرر الرأس الكامل يملكه P4 ويحمّل بياناته بنفسه.
  2. **شريط المراحل الخمس:** بلاطة (أيقونة + عنوان + عنوان فرعي + رقم) من خريطة `ProductStage` في P1 (لا تكرر الخريطة). هاتف: شبكة عمودين بلا عنوان فرعي؛ تابلت: خمس في صف؛ مكتب: بعنوان فرعي. إن لم يكفِ `AppTabs` لهذا النمط فوسّعه في Core بتوافق رجعي مع توثيق في CORE_MAP وCORE_USAGE واختباراته؛ **ممنوع بديل داخل الميزة (O-2).** نقطة dirty على التبويب من `dirtyKeys` عبر خريطة `ProductSectionKey ← تبويب`.
  3. **مجموعات المرحلة الأولى (UI-05):** ثلاث مجموعات تنقل (الأساسي ومكان المنتج / التصنيف الوصفي والخامات / الخصائص والمتقدم) تظهر فقط عند نشاط المرحلة الأولى؛ النقر يغيّر `tab/section` ويمرّر إلى عنوان الكتلة بـ`anchorId`؛ هاتف: شريط أفقي قابل للتمرير. ليست Routes ولا Cubits مستقلة.
  4. **مضيف المحتوى:** يبني من سجل `ProductBlockSpec` كتل التبويب/القسم الحالي مرتبة بـ`order`، ويلفّ كل كتلة بـ`ProductBlockFrame` (ملكية shell): رقم الكتلة `codeMono`، `titleKey`، `descriptionKey`، شارة «يُحفظ مع تعريف المنتج» على كل كتل بيانات CAT-02 (لا شارة «يُطبَّق فوراً» أبداً). يمرّر `readOnly` لكل كتلة. التبويبات كسولة: لا تُبنى كتل تبويب لم يُفتح، وتبقى الأقسام التي فُتحت حيّة (بقاء dirty عند التبديل).
  5. **التخطيط:** `AdaptiveLayout` بعرض الحاوية لا الشاشة. مكتب ≥1200: عمودان، الرئيسي ثم عمود المعاينة بعرض token (إن لم يوجد token مناسب في `AppComponentSize` فاطلب إضافته في وصف PR ولا تضع رقماً). تابلت/هاتف: عمود واحد والمعاينة تحت النموذج. عمود المعاينة يركّب `ProductPreviewColumn` من P1 كما هو (placeholder حتى يدمج P13).
  6. **شريط الحفظ السفلي:** نقطة حالة ونص (idle / dirty / saving / saved / conflict / error) + آخر حفظ + «تراجع عن التغييرات» (تأكيد بـ`showConfirmDialog` ثم `discard` لكل الأقسام الحيّة) + «حفظ» يعرض `dirtyCount` ومعطّل عند: لا تغييرات، حفظ جارٍ، `readOnly`. عند وجود issues حاجبة يُظهر `InlineBanner` بملخص مرتبط يقود لأول قسم/حقل. **لا «Saved» ولا مسح dirty قبل نجاح الاستجابة.** سطح `surface` وحد علوي `outlineVariant`، بلا blur، مع safe-area.
  7. **التعارض ERP30:** تبقى تعديلات المستخدم، يتوقف الحفظ، ويظهر إجراء واحد «إعادة تحميل وتجاهل تعديلاتي» بتأكيد؛ عند التأكيد: إعادة قراءة الملخص وضبط خط الأساس ثم `discard` لكل الأقسام فتُعيد تحميل نفسها. لا كتابة فوق نسخة أحدث.
  8. **الخروج:** `UnsavedChangesGuard` عند `dirtyCount > 0` (رجوع التطبيق وزر المتصفح)؛ لا تأكيد عند تبديل التبويب أو المرحلة.
  9. **الموقع والروابط:** `ProductDetailsLocation` ↔ query؛ تبديل التبويب والقسم باستبدال المدخل الحالي (لا تضخيم سجل التنقل)؛ تحديث الصفحة يحافظ على `tab/section`؛ رابط غير صالح ← `basic`.
  10. **الرأس:** `AppBreadcrumb` (الكتالوج / المنتجات / الاسم)، العنوان، شارة الحالة (`draft=warning`, `published=success`, `archived=neutral` بنص وليس باللون وحده)، رمز الموديل LTR بخط `codeMono` · الماركة · عدد المتغيرات، وزر «مراجعة المنتج» ينقل إلى `tab=review`. لا إجراءات دورة الحياة هنا (P12). ذيل الصفحة: رابط «التالي: …» للتبويب التالي.
  11. **حالات الصفحة:** Loading (`AppSkeleton`)، لم يُعثر (`AppEmptyState` مع رجوع)، Permission Denied عند 403، Error مع إعادة محاولة (GET فقط). لا `SnackBar`.
  12. كل النصوص في `ShellKeys` عربي وإنجليزي (مفاتيح مبذورة من P1)، والألوان والمقاسات عبر `context.ui` فقط.
- **اختبارات:** Cubit/Widget بـfakes يدوية للمنسق والأقسام: خريطة الموقع (كل tab/section، deep-link، تحديث، غير صالح)، اختيار المرحلة ونقطة dirty، شريط الحفظ في الحالات الست وقواعد التعطيل، الخروج بوجود dirty وغيابه، مسار التعارض كاملاً (بقاء التعديلات ثم إعادة التحميل بتأكيد)، `readOnly` (لا شريط حفظ ولا أزرار كتابة)، الحالات الأربع للصفحة، أن الكتل الكسولة لا تُبنى قبل فتح تبويبها، وأن dirty يبقى بعد التبديل. مصفوفة 360/600/900/1200 × RTL/LTR × فاتح/داكن مع `tester.takeException()`. لا `SnackBar` في أي مسار.
- **ممنوع:** لمس ملفات P1 المجمّدة (`details/shared/*`، `key_registry.dart`، `app_di.dart`، `route_registry.dart`، `products_routes.dart`)؛ بناء محتوى أي كتلة أو المعاينة أو أزرار دورة الحياة؛ تغيير دلالات المنسق؛ نسخ خريطة المراحل؛ أرقام بصرية حرفية؛ تحميل محرر الرأس الكامل (P4) أو كتابة `updated_at` من مكان آخر.

---

## القسم E — القرارات المضافة (تُلحق بجدول §4 بالأرقام 18–25)

| # | القرار | الأثر |
|---|---|---|
| 18 | الموجة 0 = P1 وحده؛ P2 بعده | لا تعارض دمج في `key_registry` وDI |
| 19 | لا مجلد `catalog/shared`؛ توسعة الـlookup الموجود في `catalog/products` | لا نسختين لـlookup؛ ADR-0004 لا يمنع داخل الميزة |
| 20 | `getLookup` القديم يبقى؛ `searchLookup` جديد بجانبه | CAT-01 لا تنكسر |
| 21 | لا cache عام للـlookups في الإصدار الأول؛ `refresh()` صريح | تفادي بيانات قديمة بعد الإضافة السريعة |
| 22 | `section` صالح يفرض `tab=details`؛ `tab` غير صالح ← `basic` | روابط UI-05 تعمل حتى بلا `tab` |
| 23 | تبديل التبويب/القسم باستبدال مدخل التنقل | سجل المتصفح لا يتضخم |
| 24 | الـshell المصدر الوحيد لخط الأساس `updated_at` | لا تضارب بين الرأس والمنسق |
| 25 | عمود المعاينة بتمرير مستقل على المكتب بدل «sticky» معقد | أبسط حل يمرّ CI بلا مُصرِّف محلي (قابل للعكس) |
