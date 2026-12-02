# CAT-02 — برومتات تنفيذ الواجهة (متوازية، منفّذون بلا بيئة Flutter)

محدّث بتاريخ 2026-12-02؛ يُنشأ فرع العمل من الفرع الأساس المحدد في تعليمات المهمة بعد جلب آخر تحديثاته. قُرئ: AGENTS.md، مواصفة CAT-02 (R1–R13 وUI-01..05)، UI Build Spec، تحليل التنفيذ، سجل القرارات، دراسة QuickCreate، DEV-03، ARCHITECTURE\_RULES، CORE\_MAP، flutter-ci.yml، اختبارات test/architecture، وكود catalog/products.

## 1. ما وجدته في المستودع وأثره على الخطة

- Core للخطوة 1 جاهز (AppStepper، AppChipSelect، AppTabs.dirty، AppColorSwatch.split) ولا مستهلك له بعد.
- طبقة CAT-01 (قائمة المنتجات: data/domain/presentation ومسار بـquery params) موجودة فعلاً رغم قرار 2أ بتأجيلها ← لا نبنيها، نربط التنقل فقط. وحدة الحفظ الحالية لـB-57 (command/result/repository/use case + DI) موجودة ← ننسّق فوق `SaveProductDefinitionUseCase` ولا نكرر command/result/repository.
- **Lookups موجودة:** `CatalogLookupRepository.getLookup(kind)` و`CatalogLookup(id, name, code)` و`CatalogLookupKind` (productTypes, brands, countries, categories, genders) و`GetCatalogLookupUseCase` داخل `catalog/products` (domain + data). قراءتها كاملة بلا ترقيم ولا بحث خادمي. **P2 يمدّدها ولا يبني بديلاً موازياً ولا مجلد `catalog/shared`.**
- **وحدة الحفظ جاهزة لـB-57:** `ProductDefinitionSaveCommand` تقبل الأقسام الثلاثة عشر وترفض `header.status` و`header.variant_key`، و`ProductDefinitionSaveResult` تحمل خرائط الـID و`storageCleanupPaths`، والمصدر البعيد يرسل `p_expected_updated_at` بصيغة ISO UTC. لذلك يستعمل P1 `SaveProductDefinitionUseCase` الموجود ولا ينشئ command/result/repository ثانياً.
- غير موجود: `catalog/shared`، مجلد `details/`، مسارا `/new` و`/:id`، وأي مستهلك لـQuickCreate.
- B-42 محفوظ للتوافق؛ B-57 `save_product_definition_full` وB-60 trigger مطبقان ومختبران SQL على مشروع الاختبار `mgtkjmkaydqrugvhplci`. REST/JWT غير متحقق، فلا تدّعِ أن التكامل API-verified.
- CI: push إلى `merge/**` أو `integration/**` ينسّق Dart ويدفع commit بوت `[skip ci]` ثم `analyze --no-fatal-infos` ثم `flutter test` كاملاً (بما فيه test/architecture). PR يفحص التنسيق دون إلزام. لا Flutter محلياً ← CI هو المُصرِّف الوحيد.
- `feature_imports_test` يعدّ `catalog` ميزة واحدة فلا يمنع الاستيراد بين catalog/products وcatalog/brands، لكن ADR-0004 وCAT-02 §1.1 يمنعانه ← يُفرض بالمراجعة وبنص البرومتات.
- **حُسم التعارض:** المتغيرات والباركود وmetadata الصور تُحفظ مع تعريف المنتج عبر زر الحفظ العام B-57. إنشاء المسودة ودورة الحياة منفصلان؛ رفع bytes إلى Storage يسبق RPC، ولا يعني حفظ metadata.

## 2. التسلسل والتوازي

| # | البرومت | الخطوة | الحالة / يعتمد على | يتوازى مع |
| --- | --- | --- | --- | --- |
| P1 | العقود والهيكل التأسيسي | 3 (معماري) | **نُفِّذ ودُمج في `vscode` عبر PR #62 بتاريخ 2026-12-02، وتنتظر تأكيد CI أخضر. المرجع: `CAT-02_P1_STATUS.md`.** | — |
| P2 | Lookups والمنتقيات المشتركة | 2 | P1 مدمج؛ يحتاج هيكل `pickers` | P3أ |
| P3أ | إطار الصفحة Shell: الصفحة والمراحل والمجموعات والمحتوى والتخطيط والموقع والرأس والحالات | 3 | P1 مدمج | P2 |
| P3ب | إطار الصفحة Shell: الحفظ والتعارض والخروج | 3 | P3أ | P4–P13 وفق تبعيات كل برومت |
| P4 | المعالج W1/W2 + تبويب الأساسي | 3 | P1، P2؛ يتضمن شرط صلاحية صفحة المعالج الموضح بعد P3 | P3أ، P3ب، P5–P13 |
| P5 | الألوان البسيطة والمركبة | 4 و4ب | P1، P2 | البقية |
| P6 | مجموعات المقاسات والمقاسات | 4 | P1، P2 | البقية |
| P7 | المتغيرات (مولد، SKU، قائمة) | 5 | P1 | البقية |
| P8 | الباركود (يدوي، داخلي، مسح) | 5 | P1 | البقية |
| P9 | التصنيف الوصفي والخامات | 6 | P1، P2 | البقية |
| P10 | الخصائص | 7 | P1 | البقية |
| P11 | الصور | 9 | P1 | البقية |
| P12 | المراجعة والنشر والأرشفة | 8 | P1 | البقية |
| P13 | المعاينة الحية وبطاقة الجاهزية | R1 | P1 | البقية |
| P14 | مصفوفة لون × مقاس | 5ب | P5، P7، P13 | P15 |
| P15 | طباعة ملصقات الباركود | آخر تسليم | P7، P8 | P14 |
| P16 | التحصين والإغلاق | 10 | الكل | — |

**الموجات:** 0 = P1 (منفّذ ومُدمج؛ إغلاقه النهائي مرتبط بتأكيد CI الأخضر). 1 = P2 وP3أ بالتوازي بعد اعتماد عقود P1. 2 = P3ب بعد P3أ؛ ويمكن أن يتوازى مع P4–P13 متى اكتملت تبعيات كل منها. P4 وP5 وP6 وP9 تنتظر P2 حيث تعتمد على منتقياته؛ بقية البرومتات تتبع تبعيات الجدول. 3 = P14 ∥ P15 بعد اكتمال متطلباتهما. 4 = P16 بعد الكل. لكل برومت فرعه وPR مستقل؛ لا يتشاركون إلا العقود المشتركة المسلّمة في P1.

**ملاحظة للمالك — تقسيم P1 (تاريخية):** كان من الممكن تقليل مخاطرة P1 بتقسيمه إلى P1أ (المجلدات، enums المفاتيح، دوال DI، placeholders، المسارات والصفحات والحارس، واختبار الحدود) وP1ب (عقود `details/shared` واختباراتها). هذا اقتراح تخطيط للمالك وليس تعليمة للمنفّذ؛ P1 نُفّذ ودُمج بالفعل عبر PR #62.

## 3. البداية والقواعد المشتركة المضمّنة في كل برومت

**قاعدة إلزامية:** كل برومت P1–P16 في هذا الملف يتضمن هذه البداية المشتركة حكماً؛ على المنفّذ تطبيقها كاملة دون أن يطلب المالك نسخ هذا القسم أو إضافته إلى نص خارجي. عند استدعاء برومت بالاسم، اقرأ هذا القسم ثم تعليمات البرومت المحدد. لا تعتبر سطر «نفّذ Pn» بديلاً عن هذه البداية.

أنت منفّذ لجزء من واجهة CAT-02 (تفاصيل المنتج) في مشروع Flutter محاسبي (VAUDE ERP): Feature-first، GetIt + Cubit + Dio + Supabase. مرجع التنفيذ هو **الفرع الأساس المحدد في تعليمات المهمة، وافتراضه `vscode` إذا لم يُذكر غيره**. اقرأ `AGENTS.md` أولاً ثم `CLAUDE.md`، وبعدهما اقرأ المراجع المشتركة التالية قبل أي تعديل:
- `docs/architecture/ARCHITECTURE_RULES.md`
- `docs/architecture/CORE_MAP.md` ثم افحص ملفات المصدر الفعلية قبل استعمال أي API.
- `docs/architecture/CORE_USAGE.md` عند استخدام أي خدمة أو Widget أو عقد من Core.
- `docs/architecture/FEATURE_CHECKLIST.md` لمراجعة النطاق والطبقات وDI والاختبارات والتسليم.
- `docs/architecture/KNOWN_PITFALLS.md` و`docs/design/SCREEN_BUILD_PLAYBOOK.md`؛ قراءتهما إلزامية لكل P1–P16.

**المراجع الخاصة:** بعد المشتركة، اقرأ كل ما يذكره بند «اقرأ» داخل البرومت المطلوب. أي مرجع لا يحتاجه إلا برومت محدد يوضع في بند «اقرأ» لذلك البرومت، ولا يُحمّل على بقية المنفذين. لا تتجاوز مرجعاً مسمى ولا تستبدله بملخص أو معرفة سابقة. إذا كان المسار المذكور غير موجود، ابحث عن اسمه الحالي في شجرة المستودع ووثائقه؛ لا تخمّن ولا تتوقف قبل محاولة تحديد الاسم الصحيح، ثم وثّق المسار البديل الذي وجدته.

**أولوية المراجع عند التعارض (تُذكر وتُطبّق هنا مرة واحدة):** `AGENTS.md` و`CLAUDE.md` وقواعد المعمارية ← `docs/backend/DATA_MODEL.md` للعقود والحقائق الخلفية ← مواصفة CAT-02 وسجل قراراتها ← UI Build Spec للتقديم البصري. لا تخترع قواعد محاسبية أو منتجية.

1. **البيئة:** لا Flutter ولا Dart محلياً (لا analyze ولا test ولا format ولا build_runner). التحقق البرمجي الوحيد هو GitHub Actions «Flutter CI».
2. **الفرع وCI:**
   - أنشئ فرعاً من أحدث رأس للفرع الأساس المحدد في تعليمات المهمة، ولا تفترض أن `vscode` هو الأساس إذا سمّت المهمة فرعاً آخر.
   - افتح PR (Draft) باتجاه الفرع الأساس نفسه. لا تدمج ولا تدفع إلى الفرع الأساس.
   - عند الدفع إلى `merge/**` أو `integration/**` قد ينسّق CI ملفات Dart ويدفع commit بوت `[skip ci]`؛ نفّذ `git pull --rebase` قبل أي push لاحق.
   - بعد كل push انتظر انتهاء الـrun، اقرأ الخطوة الفاشلة، صحّح وكرّر. الحد 8 دورات؛ إن تعذّرت قراءة السجلات أو تكرر الفشل نفسه 3 مرات فتوقف واكتب في PR رابط الـrun والخطوة ونص الخطأ.
   - `analyze` يفشل عند warning/error (info مسموح). لا تدّعِ نجاحاً إلا إذا ظهر أخضر في CI؛ اذكر SHA ورابط الـrun.
3. **الكتابة دون مُصرِّف:** انسخ بنية ميزة مرجعية موجودة (brands/colors للـCRUD، catalog/products للبيانات) بدل الابتكار؛ أنواع صريحة، بلا dynamic وبلا generics معقدة، ملفات صغيرة، imports لما تستعمله فقط. ممنوع: freezed/json_serializable/hive_generator/build_runner وأي ملف مولَّد؛ ممنوع إضافة حزم أو لمس pubspec.yaml/pubspec.lock إلا إذا نص البرومت صراحة؛ الكيانات Equatable مكتوبة يدوياً وfromJson يدوي. لا تعدّل ملفات لا تخصك.
4. **قواعد المشروع:** Core أولاً (CORE_MAP ثم الكود)؛ `context.ui` للألوان والمقاسات (لا أرقام ولا Colors.* ولا Icon/TextFormField خام)؛ كل نص AppKey بعربي وإنجليزي (أضف قيماً إلى enum مجلدك المهيَّأ؛ لا تنشئ enum جديداً ولا تلمس key_registry خارج موضع CAT-02 المحدد في P1)؛ الشرطة «—» عبر مفتاح Core موجود لا نص حرفي؛ أخطاء ExceptionMapper ← Failure ← AppKey؛ لا BuildContext بعد await؛ أغلق الاشتراكات؛ لا Dio داخل Feature ولا شبكة داخل Widget؛ RTL/LTR وفاتح/داكن؛ SKU والباركود وslug LTR. كل بلوك ينشر إلى ProductPreviewHub شريحته وStepStatusSlice لخطوته وفق عقد P1.
5. **حدود الاستيراد الفعلية (مطابقة لـ`test/architecture/catalog_details_boundaries_test.dart`):**
   - يجوز لملفات `details/<مالك>/**` استيراد `details/shared/**`، و`products/domain/**`، و`products/di/**`، و`products/presentation/routing/**`، وCore.
   - يمنع استيراد مالك شقيق داخل `details/<مالك>/**`، كما يمنع استيراد `products/data/**` أو `products/presentation/**` خارج `presentation/routing/**` أو أي ميزة أخرى تحت `features/catalog/**`.
   - إذا احتاج P2 طبقة data خاصة بالمنتقيات، فمكانها `details/pickers/data/**` ولا تستورد من `products/data/**`. أما توسيع lookup القائم نفسه فيكون في ملفات `products/domain/**` و`products/data/**`؛ هذه الملفات خارج شجرة الملفات التي يفحصها اختبار حدود details، لكن لا يجوز لمالك داخل details استيرادها مباشرة.
   - اختبار الحدود يمسح مستوردي `details/**` ويمنع أي وجهة داخل catalog خارج الاستثناءات أعلاه؛ لا توسّع الاستثناءات في البرومتات.
6. **حالة إثبات Backend:** لا تنفذ migrations ولا تعدل قاعدة Supabase من مهام UI. اعمل مقابل العقد المطبق واختبر بـfakes يدوية. B-57/B-60 مختبران SQL فقط؛ REST/JWT وStorage API pending verification. لا تدّعِ تحقق RLS أو RPC عبر HTTP أو trigger عبر REST.
7. **متى تتوقف:** فقط عند قرار منتج جديد أو تناقض بين وثيقتين لا يحسمه ترتيب المراجع. غير ذلك اختر وفق القرارات المسجلة ودوّن اختيارك تحت «قرارات اتخذتُها» في PR.
8. **تقرير PR:** ما نُفّذ، الملفات، الاختبارات، رابط/SHA آخر run أخضر إن وجد، ما لم يُنفَّذ أو لم يُتحقق، والبنود المفتوحة (وتُضاف إلى docs/OPEN_DECISIONS.md إن كانت قراراً مفتوحاً).

## 4. القرارات التي اتخذتُها (قابلة للعكس)

**الخطوط:** ملفات IBM Plex Sans Arabic بأوزان 400/500/600/700 وIBM Plex Mono بوزن 400 موجودة فعلاً تحت `assets/fonts/`، وهي معرّفة بالفعل في قسم `fonts:` داخل `pubspec.yaml` باسمَي `IBMPlexSansArabic` و`IBMPlexMono`. لذلك عبارة «غير مضمّنة الآن» غير صحيحة على رأس الفرع الذي فُحص، ولا يلزم P0 أو تعديل `pubspec.yaml` لإضافتها. على المنفّذ التحقق من استخدام `ThemeData`/tokens لهذين الاسمين وعدم إعادة نسخ الخطوط أو تغيير تسجيلها.


| # | القرار | الأثر |
| --- | --- | --- |
| 1 | عقد أولاً: P1 يهيّئ كل مشترك (مجلدات، enums مفاتيح، DI، placeholders البلوكات، المسارات) | منفّذو الموجة 1 لا يلمسون ملفاً مشتركاً ← توازٍ بلا تعارض |
| 2 | وحدة الملكية = بلوكات Figma (01.1…05.1)؛ البلوك 01.6 (slug والأصالة) يملكه P4 لأنه يحرّر header | لا محرران لحقل واحد |
| 3 | زر واحد يرسل الأقسام المحملة/المعدلة عبر use case DEV-03 إلى B-57؛ variants/barcodes/image metadata ضمن المعاملة؛ draft/lifecycle منفصلان | لا حفظ جزئي ولا كتابة مباشرة من التبويبات |
| 4 | أقسام الحفظ تُنشأ كسولاً وتبقى حية حتى مغادرة الصفحة | تبديل التبويب لا يمسح dirty |
| 5 | تعارض ERP30: تبقى تعديلات المستخدم، يتوقف الحفظ، وزر وحيد «إعادة تحميل وتجاهل تعديلاتي» بتأكيد | لا كتابة فوق نسخة أحدث |
| 6 | المعالج عبر create\_product\_draft (المسار A) مع p\_copy\_size\_groups=true وp\_copy\_sizes=false | تُنسخ مجموعات النوع فقط؛ المستخدم يختار المقاسات صراحةً |
| 7 | UI-02: بعد الإنشاء لا نسخ ولا حذف تلقائي للمقاسات أبداً | لوحة «الحالي مقابل المقترح» في P6 |
| 8 | الإضافة السريعة: Adapter مسجَّل إن وُجد، وإلا push إلى شاشة CAT-07 المالكة وrefresh عند العودة؛ لا Adapters جديدة قبل اعتماد Step 0 | الحالة محفوظة لأن صفحة المنتج تبقى تحت المكدس |
| 9 | المنتقيات: brands وcategories خادمياً بترقيم؛ types وgenders وcountries محلياً؛ التصنيفات قائمة بحث مسطحة بمسار «أب › ابن» + أساسي واحد | لا شجرة في v1 |
| 10 | SKU، سقف التوليد (200 \[يُتحقق\])، ومنفذ إلزام الوحدة (افتراضيه اختياري) كما في P7 | يُسجَّل بند مفتوح للوحدة |
| 11 | المسح = إدخال لوحة مفاتيح + Enter؛ الكاميرا خارج النطاق | بلا adapter منصة |
| 12 | الطباعة = قالب HTML في المتصفح عبر منفذ في core/platform/print؛ ملصق 50×30 مم؛ رسم الباركود بحزمة `barcode` | يحتاج موافقتك (§5) |
| 13 | لا مصفوفة إلزام: النسبة «—» والنواقص المؤكدة فقط (NOT NULL + product\_missing\_required) | لا اختراع قواعد |
| 14 | القراءة لأي authenticated والكتابة catalog.manage؛ readOnly يُمرَّر لكل بلوك؛ P1 يخفف حارس مسارات المنتجات للقراءة (D-02-04) | AUDITOR يقرأ فقط |
| 15 | CAT-01 موجودة: لا بناء؛ ربط onAdd/onRowTap بـpush وعودة بالـquery |  |
| 16 | الخطوات الثماني: كل بلوك ينشر StepStatusSlice وP12 يجمعها (الخطوة 7 من ثلاثة مصادر: صور، وصفي، خصائص) |  |
| 17 | لا أكواد مولَّدة ولا حزم جديدة (عدا barcode في P15) | لعدم وجود build\_runner محلياً |
| 18 | الموجة 0 = P1 وحده؛ P2 بعده | لا تعارض دمج في `key_registry` وDI |
| 19 | لا مجلد `catalog/shared`؛ توسعة الـlookup الموجود في `catalog/products` | لا نسختين لـlookup؛ ADR-0004 لا يمنع داخل الميزة |
| 20 | `getLookup` القديم يبقى؛ `searchLookup` جديد بجانبه | CAT-01 لا تنكسر |
| 21 | لا cache عام للـlookups في الإصدار الأول؛ `refresh()` صريح | تفادي بيانات قديمة بعد الإضافة السريعة |
| 22 | `section` صالح يفرض `tab=details`؛ `tab` غير صالح ← `basic` | روابط UI-05 تعمل حتى بلا `tab` |
| 23 | تبديل التبويب/القسم باستبدال مدخل التنقل | سجل المتصفح لا يتضخم |
| 24 | الـshell المصدر الوحيد لخط الأساس `updated_at` | لا تضارب بين الرأس والمنسق |
| 25 | عمود المعاينة بتمرير مستقل على المكتب بدل «sticky» معقد | أبسط حل يمرّ CI بلا مُصرِّف محلي (قابل للعكس) |


## 4.1 عقد Backend الحالي الملزم لكل منفذي P1–P16

- نقطة الحفظ: `POST /rest/v1/rpc/save_product_definition_full`؛ لا تستخدم `save_product_definition` (B-42) كحفظ CAT-02 الشامل، ولا تكرر منطقاً موازياً له.
- الأقسام العليا: `header, categories, genders, size_groups, sizes, colors, descriptive, attributes, option_values, variants, barcodes, product_images, color_images`. يمنع إرسال `header.status` و`header.variant_key`.
- أقسام B-42 (ومنها colors) تمثل الحالة الكاملة للقسم عند إرسالها. `variants` و`barcodes` قوائم upsert ولا يحذف الغياب منها؛ أوقف السجل بـ`is_active=false`. صور metadata تحذف بعنصر صريح `delete=true`.
- المتغير الجديد يرسل `temp_id`، ويمكن ربطه بـ`product_color_temp_id`. استهلك `color_id_map` و`variant_id_map` بعد نجاح RPC.
- الباركود الداخلي: أرسل `generate_internal=true` و`source='internal'` دون `id/barcode`; اقرأ القيمة المولدة من `generated_barcode_map`. لا تستدعِ `assign_internal_barcode` منفصلة من واجهة CAT-02.
- الصور: ارفع bytes أولاً إلى bucket `product-images` ثم أرسل المسار والmetadata إلى RPC. عند الفشل نظف الملفات الجديدة لهذه المحاولة؛ بعد النجاح احذف فقط `storage_cleanup_paths`. لا تستدعِ attach/delete RPCs المنفصلة من شاشة التفاصيل.
- نتيجة الحفظ تحتوي `product_id, updated_at, color_id_map, variant_id_map, barcode_id_map, generated_barcode_map, product_image_id_map, color_image_id_map, applied, storage_cleanup_paths`. لا تعرض Saved ولا تمسح dirty قبل نجاح الاستجابة.
- B-60 يمنع INSERT أو تغيير `color_id` إلى لون غير فعال؛ تعديل حقول رابط تاريخي دون تغيير color_id مسموح. لا تحذف أو تفصل الروابط القديمة.
- B-57/B-60 مختبران SQL فقط؛ REST/JWT وStorage API غير مثبتة. نفّذ fakes للاختبارات، وسجّل البوابات الحية pending. لا تعدّل ACL المباشرة لجداول أخرى ولا تنفذ migrations من مهام UI.

## 5. البرومتات

### P1 — العقود والهيكل التأسيسي (الخطوة 3، الجزء المعماري)

**الحالة:** نُفِّذ ودُمج في `vscode` عبر PR #62 بتاريخ 2026-12-02، وتنتظر تأكيد CI أخضر. المرجع: `CAT-02_P1_STATUS.md`.

**تنبيه اتساق للمالك:** نسخة `CAT-02_P1_STATUS.md` الموجودة على `vscode` ما زالت تعرض snapshot أقدم وتقول إن PR #62 لم يُغلق بعد. GitHub يؤكد أن PR #62 دُمج في `vscode` بتاريخ 2026-12-02؛ اعتمد حالة PR على GitHub، واستخدم ملف الحالة لتفاصيل التنفيذ والتحقق المتبقية إلى أن يُزامَن في مهمة توثيق مستقلة.

**مرجع الحقيقة:** هذا البرومت مرجع لنطاق وعقد P1 التاريخي. عند أي اختلاف بين نصه وبين التنفيذ أو أسماء العقود، تكون `docs/implementation/CAT-02_UI_CONTRACTS.md` هي المرجع الفعلي الملزم للمنفذين P2–P16، ثم يُرجع إلى المصدر البرمجي عند الحاجة للتحقق.

- **يعتمد:** لا شيء. **يتوازى مع:** لا شيء. **يحجب:** P2 وبقية البرومتات التي تعتمد على عقوده.
- **اقرأ بعد البداية المشتركة:** مواصفة المنتج `docs/design/specs/CAT-02_product_details.md` (§3–4 و§11.2–11.7 و§13)؛ UI Build Spec `docs/design/CAT-01_CAT-02_UI_BUILD_SPEC.md` (§2 و§7 و§10)؛ تحليل التنفيذ `docs/implementation/CAT-02_product_details_analysis.md` (§3–4 و§10–11)؛ سجل القرارات `docs/decisions/CAT-02_decisions_log.md`؛ `docs/implementation/CAT-02_DEV03_client_integration.md`؛ `docs/backend/DATA_MODEL.md` و`docs/backend/BACKEND_REQUESTS.md`؛ كود `catalog/products` و`catalog/di` و`core/foundation/quick_create` وFormPageTemplate وUnsavedChangesGuard وapp_di وroute_registry وroute_guards وkey_registry و`test/architecture/**`.
- **الهدف التاريخي:** تأسيس العقود والملكية والهيكل الذي يتيح لـP2–P16 التنفيذ دون تكرار عقود الحفظ أو استيراد تنفيذ مالك شقيق. البلوكات المرئية في هذه المرحلة placeholders فقط.

- **العقد المشترك الفعلي (راجع UI_CONTRACTS عند التفاصيل):**
  1. `ProductSection` يعرّف `sectionKey` و`isDirty` و`dirtyChanges` و`validate()` و`buildPayload()` و`discard()`، وتوقيع نجاح الحفظ هو `onSaved(result, {required submittedPayload})`؛ لا تستخدم الصيغة القديمة `onSaved(applied)`.
  2. `ProductDraftRegistry` يسجّل الأقسام، يجمع dirty فقط، يرفض مفاتيح B-57 المكررة، يبني `ProductDraftSnapshot` غير قابل للتعديل ويحفظ payload الخاص بكل قسم كي يوزّع نتيجة الحفظ على الأقسام التي أُرسلت فعلاً.
  3. `ProductDraftCoordinatorCubit` يستدعي `SaveProductDefinitionUseCase` الموجود عبر `ProductDefinitionSaveCommand`؛ لا ينشئ command/result/repository موازياً. يمرر `expectedUpdatedAt` كما استلمه، يمنع الحفظ عند issues أو غياب dirty/baseline، ويحافظ على تعديلات الأقسام عند ERP30. بعد النجاح يحدّث baseline وينشر `SaveCompleted`.
  4. `ProductDetailsEvents` يتضمن الأحداث typed ومنها `StorageCleanupFailed`؛ فشل تنظيف Storage بعد نجاح RPC حدث منفصل ولا يلغي الحفظ الناجح. `ProductPreviewHub` يوزع شرائح preview typed.
  5. `ProductDetailsScope` يحمل `productId/readOnly/canManage/registry`، وتُنشأ الأقسام كسولاً عبر `ensure(key, factory)` وتبقى حية طوال عمر صفحة المنتج.
  6. `ProductDetailsLocation` يضبط tab/section/anchor، وsection صالح يفرض `tab=details`، والقيم غير الصالحة تُطبّع إلى basic/تُهمل وفق UI_CONTRACTS.
  7. المراحل `ProductStage` هي identity وconfiguration وsalesUnits وvisualContent وreview؛ مجموعات المرحلة الأولى `ProductStageGroup` هي identity وclassification وadvanced.
  8. `ProductBlockSpec` يتضمن id/tab/section/order/builder/titleKey/descriptionKey/badgeKey?/anchorId/stage/stageGroup? وsaveMode؛ وسجل الكتل الفعلي هو `ProductBlockRegistry` مع رفض id المكرر.
- **الملكية والكتل المسجلة:** 13 كتلة placeholders إضافة إلى `ProductPreviewColumn`. الكتلة 01.6 `AdvancedSettingsBlock` يملكها مجلد `basic`، ومسجلة في `tab=details` و`section=attributes` و`order=60` ضمن مجموعة «المتقدم» (`ProductStageGroup.advanced`). لا تنقل ملكيتها إلى attributes؛ راجع جدول الملكية في UI_CONTRACTS.
- **تركيب سجل الكتل:** يتم في `lib/app/features/catalog/products/di/product_details_blocks_di.dart` عبر `registerProductDetailBlocks()`؛ لا تعِد تسجيل المخزون من DI آخر.
- **الهيكل والصفحات:** مجلدات details تشمل shared/shell/preview/wizard/basic/colors/sizes/variants/barcodes/descriptive/attributes/images/publish/pickers. صفحة `ProductDetailsPage` في shell وصفحة `ProductWizardPage` في wizard؛ ملفات المسارات تشير إليهما ولا تنشئ صفحات بديلة داخل routing.
- **الاختبارات والحدود:** العقود واختبارات registry/coordinator/location/hub/blocks/access/routes/storage موجودة بالفعل. اختبار `test/architecture/catalog_details_boundaries_test.dart` يفرض حدود الاستيراد كما صيغت في §3 بند 5؛ لا تعِد وصف استثناءات أوسع من الاختبار.
- **معيار حالة P1:** التنفيذ مدمج في `vscode` عبر PR #62؛ لا يُعلن P1 مغلقاً نهائياً قبل تأكيد CI الأخضر. REST/JWT وStorage HTTP/RLS الحي غير مثبتة.

---



### P2 — Lookups والمنتقيات المشتركة (الخطوة 2)

- **يعتمد:** P1 المدمج (هيكل `pickers` فقط). **يتوازى مع:** P3أ. **يحجب:** P4 جزئياً (W1/W2 و01.1/01.2)، وP5 وP6 وP9 للمنتقيات.
- **اقرأ:** CAT-02 §11.7 و§11.7.1 و§11.10؛ UI Build Spec §7.3؛ تحليل التنفيذ §11؛ `docs/backend/DATA_MODEL.md`؛ كود lookup الحالي في `catalog/products/domain` و`catalog/products/data`، وQuickCreate، ومكوّنات Core SearchableDropdown وAppChipSelect وSortPanel وPostgrestValue، وأداة debounce في CAT-01.
- **الهدف:** تمديد lookup الموجود والمنتقيات المشتركة؛ لا تنشئ lookup موازياً أو شاشة/كتلة منتج.
- **نفّذ:**
  1. **توسعة lookup دون كسره:** أبقِ `getLookup(kind)` و`CatalogLookup` بتوقيعهما لأن CAT-01 تستهلكهما. أضف `LookupQuery` و`LookupPage` و`searchLookup(kind, query) ← Either<Failure, LookupPage>`.
  2. **أنواع إضافية:** أضف دفعة واحدة إلى `CatalogLookupKind`: `colors`, `units`, `ageGroups`, `seasons`, `collections`, `sports`, `tags`, `materials`, `fabricTypes`, `careInstructions`. تحقق من أسماء الجداول والأعمدة في DATA_MODEL؛ لا تفلتر على عمود غير موجود. أنواع المقاسات ومجموعاتها خارج P2.
  3. **شمول كل switch/map:** قبل إضافة قيم إلى `CatalogLookupKind` ابحث في كامل `lib/` و`test/` عن كل `switch` أو `map` شامل عليه، خصوصاً في `catalog_lookup_remote_data_source_impl` و`products_filter_bar`، وحدّثها كلها؛ لأن `analyze` يفشل عند وجود switch غير شامل.
  4. **الخادمي مقابل المحلي:** brands وcategories خادمياً بترقيم وبحث وترتيب ثابت؛ productTypes وgenders وcountries وبقية المراجع الصغيرة محلياً. لا فرز أو فلترة محلية على صفحة جزئية من بيانات خادمية.
  5. **البحث:** بالاسم والكود والاسم البديل إن وجد عموده؛ استخدم تهريب Core الموجود لـ`%` و`_`؛ debounce 300ms وآخر طلب يفوز مثل CAT-01.
  6. **الفلاتر:** الفعّالة فقط افتراضياً؛ فلتر الأب للتصنيفات إذا كان parent_id موجوداً. لا فلاتر شكلية، والشرائح النشطة قابلة للإزالة ولا تسقط عند تغيير البحث.
  7. **LookupPickerCubit:** Factory لكل منتقٍ، حالات Loading/Content/Empty/NoResults/Error/LoadingMore، ترقيم، retry، والاختيار المحدد يبقى عند تغيير البحث/الفلتر/الصفحة. لا cache عام؛ refresh صريح.
  8. **واجهات المنتقي:** `LookupSinglePicker` و`LookupMultiPicker` و`CategorySelectionPicker` في `details/pickers/presentation/widgets/`; دعم لوحة المفاتيح وSemantics وحد اللمس وRTL/LTR، بلا نصوص حرفية.
  9. **QuickAddCoordinator:** استراتيجية launcher للقيم الموجودة في QuickCreateKind، أو route إلى شاشة CAT-07 المالكة، أو none للمشتقات/المحررات المتخصصة. لا تضف QuickCreateKind أو launcher جديداً قبل اعتماد Step 0.
  10. **الصلاحية والمفاتيح وDI:** الإضافة السريعة تظهر فقط عند `scope.canManage`؛ كل النصوص في PickersKeys عربي/إنجليزي؛ سجّل من `registerPickersDi()`، ووفّر Barrel واحداً.
  11. **حدود data:** إن احتاجت المنتقيات طبقة data خاصة بها فلتكن داخل `details/pickers/data/**`، ولا تستورد من `products/data/**`. توسيع lookup الموجود نفسه يتم في ملفات `products/domain/**` و`products/data/**` مباشرة، مع إبقاء CAT-01 متوافقة؛ هذه التوسعة ليست إذناً لملفات details باستيراد products/data.
- **اختبارات:** Repository للاستعلام والتهريب والترتيب والفلاتر والفشل؛ Cubit للـdebounce والصفحات والاختيار والـretry؛ QuickAddCoordinator للمسارات والصلاحيات؛ Widgets عبر RTL/LTR والثيمين والأحجام ولوحة المفاتيح. أضف اختباراً يغطي **كل قيمة جديدة** في تعيين الجدول/مصدر lookup المناسب. اختبار ثبات CAT-01 يثبت أن التوقيعات القديمة لم تتغير.
- **ممنوع:** إنشاء `catalog/shared`؛ إضافة QuickCreateKind/launchers جديدة؛ بناء شاشات أو كتل المنتج؛ استيراد brands/colors/categories؛ تعديل Core إلا عند نقص لازم مع توثيق وتوافق رجعي؛ فرز أو فلترة محلية لصفحة خادمية؛ واستيراد `products/data/**` من أي ملف داخل `details/**`.

---



### P3أ — إطار الصفحة Shell: الصفحة والمراحل والمحتوى والتخطيط (الخطوة 3)

- **يعتمد:** P1 المدمج. **يتوازى مع:** P2. **يملك:** `details/shell/` والصفحة والرأس والمراحل والمجموعات ومضيف الكتل والتخطيط والموقع والحالات؛ لا يملك محتوى أي كتلة.
- **اقرأ:** UI Build Spec §7.2 و§7.3 و§9.4 و§9.5 و§10 و§11.1 و§12؛ CAT-02 §11.3 و§11.4 و§11.12؛ تحليل التنفيذ §10؛ `CAT-02_UI_CONTRACTS.md`; كود AppTabs وAppPageHeader وAppBreadcrumb وAppBadge وAppSkeleton وAppEmptyState وInlineBanner وUnsavedChangesGuard وFormPageTemplate وScreenEngine وAdaptiveLayout وربط brands بالمسار.
- **الهدف:** بناء هيكل صفحة تفاصيل المنتج فوق placeholders P1، دون تنفيذ شريط الحفظ أو منطق التعارض أو حارس الخروج (تلك مسؤولية P3ب).
- **نفّذ:**
  1. **ProductDetailsPage ودورة الحياة:** استبدل placeholder الصفحة في `details/shell/presentation/pages/`. لكل instance من الصفحة أنشئ instance خاصاً به من `ProductDraftRegistry` و`ProductDetailsEvents` و`ProductPreviewHub` و`ProductDetailsScope` و`ProductDraftCoordinatorCubit`. أغلق Events وHub والمنسق في `dispose`. لا تسجل أياً منها Singleton في DI. أضف اختباراً يثبت الإنشاء لكل صفحة والإغلاق عند dispose.
  2. **ملخص الرأس:** اقرأ productId من المسار وحمّل `ProductHeaderSummary` (id/name/model_code/status/brand/عدد المتغيرات/updated_at) عبر use case قراءة فقط في `details/shell/{domain,data}`. الـshell وحده يضبط baseline عبر setBaseline؛ محرر الرأس الكامل لـP4.
  3. **المراحل الخمس:** اعرض ProductStage من خريطة P1 دون نسخها؛ هاتف شبكة عمودين، تابلت خمس في صف، مكتب مع عنوان فرعي. نقطة dirty من dirtyKeys عبر خريطة ProductSectionKey إلى التبويب.
  4. **مجموعات المرحلة الأولى:** اعرض مجموعات identity/classification/advanced فقط عند المرحلة الأولى؛ النقر يغيّر tab/section وينتقل إلى anchorId. الهاتف شريط أفقي قابل للتمرير. ليست Routes ولا Cubits مستقلة.
  5. **مضيف الكتل والإطار:** اعرض ProductBlockSpec الحالي داخل ProductBlockFrame، مع رقم الكتلة والعنوان والوصف وشارة «يُحفظ مع تعريف المنتج»، ومرّر readOnly. لا تبنِ محتوى الكتل.
  6. **الترتيب الافتراضي لتبويب details:** عندما تكون `tab=details` ولا يوجد section محدد، اعرض الكتل بترتيب المراحل: `identity` ثم `configuration` ثم `salesUnits` ثم `visualContent`، ثم `order` داخل المرحلة. لا تستخدم قيمة `order` الخام وحدها؛ فكتلة الصور 04.1 (order 10) يجب ألا تسبق الكتلة الوصفية 01.3 (order 30). أضف اختبار ترتيب صريحاً يثبت ذلك.
  7. **التحميل الكسول:** الأقسام/الكتل الكسولة تُنشأ عبر `ProductDetailsScope.ensure(key, factory)` فقط؛ لا تنشئ Section مباشرة من Widgets أو Cubits ولا تسجلها خارج scope. لا تُنشأ كتل التبويبات غير المفتوحة، وتبقى instances المحمّلة حية عند التبديل كي لا تضيع dirty.
  8. **التخطيط المتجاوب:** AdaptiveLayout بعرض الحاوية لا الشاشة. مكتب ≥1200 عمودان، الرئيسي ثم المعاينة بعرض token؛ إن لم يوجد token مناسب اطلبه في وصف PR ولا تضع رقماً. تابلت/هاتف عمود واحد والمعاينة أسفل النموذج. ProductPreviewColumn يبقى placeholder حتى P13.
  9. **الموقع والروابط:** ProductDetailsLocation ↔ query؛ استبدل مدخل التنقل عند تغيير tab/section؛ تحديث الصفحة يحافظ على tab/section؛ الرابط غير الصالح يعود إلى basic.
  10. **الرأس:** AppBreadcrumb، العنوان، شارة الحالة بنص لا لون فقط، model_code LTR بخط codeMono، الماركة وعدد المتغيرات، وزر مراجعة المنتج إلى tab=review. لا إجراءات دورة الحياة (P12)، وذيل «التالي».
  11. **حالات الصفحة:** Loading عبر AppSkeleton، Not Found عبر AppEmptyState مع رجوع، Permission Denied عند 403، وError مع إعادة محاولة GET فقط. لا SnackBar.
  12. **النصوص والتصميم:** ShellKeys عربي/إنجليزي؛ الألوان والمقاسات عبر context.ui فقط.
- **اختبارات:** إنشاء الموارد لكل صفحة وإغلاق Events/Hub/Cubit عند dispose؛ خريطة المراحل والمجموعات ونقاط dirty؛ ترتيب details بلا section وفق stages (identity → configuration → salesUnits → visualContent)؛ أن الإنشاء الكسول لا يحدث إلا عبر scope.ensure؛ الموقع/deep-link/refresh/invalid؛ بقاء dirty بعد التبديل؛ الحالات الأربع؛ مصفوفة responsive وRTL/LTR والثيمين مع tester.takeException().
- **ممنوع:** تنفيذ شريط الحفظ أو ERP30 أو UnsavedChangesGuard (P3ب)؛ بناء محتوى الكتل أو المعاينة؛ استيراد مالك شقيق أو `products/data/**` أو `products/presentation/**` خارج `presentation/routing/**` أو أي ميزة أخرى تحت `features/catalog/**`؛ تغيير shared contracts أو ملفات P1 المجمّدة؛ نسخ خريطة المراحل؛ أرقام بصرية حرفية؛ تحميل محرر الرأس الكامل أو ضبط updated_at من مكان آخر.

### P3ب — شريط الحفظ والتعارض والخروج (الخطوة 3)

- **يعتمد:** P3أ وP1. **يتوازى مع:** P4–P13 بعد اكتمال P3أ، وفق تبعيات كل برومت. **يملك:** سلوك الحفظ والتعارض والخروج في `details/shell/` فقط.
- **اقرأ:** `CAT-02_UI_CONTRACTS.md`؛ CAT-02 §11.3 و§11.4؛ قرارات ERP30؛ كود showConfirmDialog وUnsavedChangesGuard وProductDraftCoordinatorCubit واختباراته.
- **نفّذ:**
  1. **شريط الحفظ السفلي:** حالة idle/dirty/saving/saved/conflict/error، آخر حفظ، تراجع بتأكيد ثم discard للأقسام الحية، وزر حفظ يعرض dirtyCount ويتعطل عند لا تغييرات أو saving أو readOnly. عند issues حاجبة اعرض InlineBanner مرتبطاً بأول قسم/حقل. لا تعرض Saved ولا تمسح dirty قبل نجاح الاستجابة. surface وحد علوي outlineVariant وsafe-area؛ بلا blur.
  2. **التعارض ERP30:** تبقى تعديلات المستخدم، يتوقف الحفظ، ويظهر إجراء واحد «إعادة تحميل وتجاهل تعديلاتي» بتأكيد؛ عند التأكيد أعد قراءة الملخص واضبط baseline ثم discard للأقسام لتعيد تحميل نفسها. لا تكتب فوق نسخة أحدث.
  3. **الخروج:** UnsavedChangesGuard عند dirtyCount > 0 لرجوع التطبيق وزر المتصفح؛ لا تأكيد عند تبديل التبويب أو المرحلة.
- **اختبارات:** حالات شريط الحفظ الست وقواعد التعطيل، discard مع التأكيد والإلغاء، مسار ERP30 كاملاً مع بقاء التعديلات ثم reload بعد التأكيد، guard مع dirty وبدونه، readOnly، وعدم ظهور SnackBar.
- **ممنوع:** تغيير دلالات ProductDraftCoordinatorCubit أو العقود المشتركة؛ كتابة baseline من مكان غير shell؛ تنفيذ محتوى الكتل أو أزرار دورة الحياة؛ استيراد مالك شقيق أو `products/data/**` أو `products/presentation/**` خارج `presentation/routing/**` أو أي ميزة أخرى تحت `features/catalog/**`.

### شرط إلزامي لـP4 — صلاحية صفحة المعالج

عند كتابة/تنفيذ P4، يجب أن تتحقق `ProductWizardPage` من `scope.canManage`. إذا كانت القيمة `false`، اعرض حالة صلاحية باستخدام `AppEmptyState` ولا تعرض نموذج الإنشاء أو أي عناصر كتابة. المسار `/catalog/products/new` يسمح حالياً بالوصول للمستخدم authenticated للقراءة؛ هذا السماح بالوصول لا يمنح صلاحية الإنشاء ولا يتجاوز فحص `canManage`. أضف اختباراً يثبت أن المستخدم الذي لا يملك `catalog.manage` يرى حالة الصلاحية ولا يرى النموذج.
