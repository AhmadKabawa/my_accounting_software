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

| # | البرومت | الخطوة | يعتمد على | يتوازى مع |
| --- | --- | --- | --- | --- |
| P1 | العقود والهيكل التأسيسي | 3 (معماري) | — | لا شيء |
| P2 | Lookups والمنتقيات المشتركة | 2 | P1 (هيكل `pickers` فقط) | P3–P13 |
| P3 | إطار الصفحة (Shell) | 3 | P1 | P2، ثم P4–P13 |
| P4 | المعالج W1/W2 + تبويب الأساسي | 3 | P1، P2 | P3، P5–P13 |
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

**الموجات:** 0 = P1 وحده، ولا يبدأ P2 قبل تسليم P1 ودمج عقوده؛ 1 = P2 وP3 يمكن أن يعملا بالتوازي بعد اكتمال P1، ثم P4…P13 وفق تبعيات الجدول (P4 وP5 وP6 وP9 تنتظر P2 حيث تعتمد على منتقياته)؛ وإن ضاق وقت مراجعتك فقسّمها: 1أ = P3،P4،P5،P6،P7 (أقصر طريق لشاشة قابلة للتجربة) ثم 1ب = P8…P13. 2 = P14 ∥ P15. 3 = P16. لكل برومت فرعه وPR مستقل؛ لا يتشاركون إلا العقود التي يسلّمها P1.

## 3. البداية والقواعد المشتركة المضمّنة في كل برومت

**قاعدة إلزامية:** كل برومت P1–P16 في هذا الملف يتضمن هذه البداية المشتركة حكماً؛ على المنفّذ تطبيقها كاملة دون أن يطلب المالك نسخ هذا القسم أو إضافته إلى نص خارجي. عند استدعاء برومت بالاسم، اقرأ هذا القسم ثم تعليمات البرومت المحدد. لا تعتبر سطر «نفّذ Pn» بديلاً عن هذه البداية.

أنت منفّذ لجزء من واجهة CAT-02 (تفاصيل المنتج) في مشروع Flutter محاسبي (VAUDE ERP): Feature-first، GetIt + Cubit + Dio + Supabase. المرجع هو رأس الفرع vscode وقت بدء المهمة، ما لم يحدد مالك المشروع فرعاً آخر صراحةً. اقرأ AGENTS.md أولاً، ثم اقرأ المراجع المشتركة التالية قبل أي تعديل:
- docs/architecture/ARCHITECTURE_RULES.md
- docs/architecture/CORE_MAP.md ثم افحص ملفات المصدر الفعلية قبل استعمال أي API.
- docs/architecture/CORE_USAGE.md عند استخدام أي خدمة أو Widget أو عقد من Core.
- docs/architecture/FEATURE_CHECKLIST.md لمراجعة النطاق والطبقات وDI والاختبارات والتسليم.
- docs/architecture/KNOWN_PITFALLS.md وdocs/design/SCREEN_BUILD_PLAYBOOK.md قبل أي برومت ينشئ أو يعدّل شاشة/Widget مرئية أو يغيّر مكوّناً في Core؛ لا تُلزم بهما برومتاً توثيقياً أو تأسيسياً لا يلمس هذه المساحات إلا إذا نص برومته الخاص على ذلك.

**المراجع الخاصة:** بعد المشتركة، اقرأ كل ما يذكره بند «اقرأ» داخل البرومت المطلوب. أي مرجع لا يحتاجه إلا برومت محدد يوضع في بند «اقرأ» لذلك البرومت، ولا يُحمّل على بقية المنفذين. لا تتجاوز مرجعاً مسمى ولا تستبدله بملخص أو معرفة سابقة. إذا كان المسار المذكور غير موجود، ابحث عن اسمه الحالي في شجرة المستودع ووثائقه؛ لا تخمّن ولا تتوقف قبل محاولة تحديد الاسم الصحيح، ثم وثّق المسار البديل الذي وجدته.

عند التعارض: AGENTS.md وقواعد المعمارية ← docs/backend/DATA_MODEL.md للعقود والحقائق الخلفية ← مواصفة CAT-02 وقائمة قراراتها ← UI Build Spec للتقديم البصري. لا تخترع قواعد محاسبية أو منتجية.

أنت منفّذ لجزء من واجهة CAT-02 (تفاصيل المنتج) في مشروع Flutter محاسبي (VAUDE ERP): Feature-first، GetIt + Cubit + Dio + Supabase. المرجع هو الفرع الأساس المحدد في تعليمات المهمة؛ اقرأ AGENTS.md أولاً ثم الوثائق التي يسمّيها برومتك. عند التعارض: القاعدة ← DATA\_MODEL ← CAT-02 §11–13 ← UI Build Spec. لا تخترع قواعد محاسبية أو منتجية.

1. **بيئتك:** لا Flutter ولا Dart محلياً (لا analyze ولا test ولا format ولا build\_runner). التحقق الوحيد هو GitHub Actions «Flutter CI».
2. **بروتوكول CI:**
   - افتح فرعاً من أحدث الفرع الأساس المحدد للمهمة باسم `merge/cat02-ui-<رقم>-<اسم>` (الدفع إلى merge/\*\* يشغّل تنسيقاً آلياً: بوت يدفع commit «style: apply Dart formatting \[skip ci\]»، فنفّذ `git pull --rebase` قبل أي push لاحق).
   - افتح PR (Draft) باتجاه الفرع الأساس المحدد للمهمة. لا تدمج ولا تدفع إلى الفرع الأساس.
   - بعد كل push انتظر انتهاء الـrun، اقرأ الخطوة الفاشلة (واجهة Actions أو `gh run view --log-failed`)، صحّح، كرّر. الحد 8 دورات؛ إن تعذّرت قراءة السجلات أو تكرر الفشل نفسه 3 مرات فتوقف واكتب في PR: رابط الـrun والخطوة ونص الخطأ ليساعدك المالك.
   - analyze يفشل عند warning/error (info مسموح): imports ومتغيرات غير مستعملة، override مفقود، null-safety.
   - `flutter test` يشغّل test/architecture/\*؛ اقرأها قبل الكتابة: no\_magic\_numbers، no\_raw\_ui\_in\_features، ui\_quality\_gate (ملفات pages/widgets/sections/dialogs ≤250 سطراً؛ ممنوع '—' حرفية في presentation؛ أي صفحة تستخدم AppDataTable/AppDataView تستخدم ListPageTemplate؛ لا SnackBar)، platform\_isolation، feature\_imports، crud\_screens\_use\_engine. ضع الجداول والقوائم في widgets/ أو sections/ لا في pages/.
   - لا تكتب أن شيئاً «نجح» إلا إذا ظهر أخضر في CI؛ اذكر SHA ورابط الـrun.
3. **الكتابة دون مُصرِّف:** انسخ بنية ميزة مرجعية موجودة (brands/colors للـCRUD، catalog/products للبيانات) بدل الابتكار؛ أنواع صريحة، بلا dynamic وبلا generics معقدة، ملفات صغيرة، imports لما تستعمله فقط. ممنوع: freezed/json\_serializable/hive\_generator/build\_runner وأي ملف مولَّد؛ ممنوع إضافة حزم أو لمس pubspec.yaml/pubspec.lock (إلا إن نص برومتك صراحة)؛ الكيانات Equatable مكتوبة يدوياً وfromJson يدوي. لا تعدّل ملفات لا تخصك.
4. **قواعد المشروع:** Core أولاً (CORE\_MAP ثم الكود)؛ `context.ui` للألوان والمقاسات (لا أرقام ولا Colors.\* ولا Icon/TextFormField خام)؛ كل نص AppKey بعربي وإنجليزي (أضف قيماً إلى enum مجلدك المهيَّأ؛ لا تنشئ enum جديداً ولا تلمس key\_registry)؛ الشرطة «—» عبر مفتاح Core موجود (CommonKeys…) لا نص حرفي؛ أخطاء ExceptionMapper ← Failure ← AppKey؛ لا BuildContext بعد await؛ أغلق الاشتراكات؛ لا Dio داخل Feature ولا شبكة داخل Widget؛ RTL/LTR وفاتح/داكن؛ SKU والباركود وslug LTR. كل بلوك ينشر إلى ProductPreviewHub شريحته وStepStatusSlice لخطوته وفق عقد P1.
5. **الحدود:** لا استيراد presentation/data/cubit بين مجلدات catalog الفرعية (brands، colors…) ولا بين مجلدات details المتجاورة؛ التواصل عبر عقود details/shared (P1) أو Core أو ملف routes. ممنوع لمس بعد P1: key\_registry.dart، app\_di.dart، route\_registry.dart، products\_routes.dart، details/shared/\*، فإن احتجت تغييراً فيها فاطلبه في وصف PR. أي تعديل Core تضيف توثيقه بإلحاق قسم بعنوان مميز في آخر CORE\_MAP وCORE\_USAGE (تفادياً للتعارض).
6. **حالة الإثبات:** لا تنفذ migrations ولا تعدل قاعدة Supabase من مهام UI. اعمل مقابل العقد المطبق أدناه واختبر بـfakes يدوية. B-57/B-60 مختبران SQL فقط؛ REST/JWT وStorage API pending verification. لا تدّعِ تحقق RLS أو RPC عبر HTTP أو trigger عبر REST.
7. **متى تتوقف:** فقط عند قرار منتج جديد أو تناقض بين وثيقتين لا يحسمه ترتيب المراجع. غير ذلك اختر وفق القرارات المسجلة ودوّن اختيارك تحت «قرارات اتخذتُها» في PR.
8. **تقرير PR:** ما نُفِّذ، الملفات، الاختبارات، رابط/SHA آخر run أخضر، ما لم يُنفَّذ أو لم يُتحقق، والبنود المفتوحة (وتُضاف إلى docs/OPEN\_DECISIONS.md إن كانت قراراً مفتوحاً).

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

ملاحظة تنظيمية: احتُفظ بالمسار المعتمد `docs/implementation/CAT-02 -- Prompts.md` كما طلب مالك المشروع؛ لم يُطبَّق اقتراح إعادة التسمية الوارد في الملحق.

## 5. البرومتات

### P1 — العقود والهيكل التأسيسي (الخطوة 3، الجزء المعماري)

- **يعتمد:** لا شيء. **يتوازى مع:** لا شيء. **يحجب:** P2 وجميع البرومتات التي تعتمد على عقوده. لا يبدأ أي منفّذ P2 قبل اكتمال P1 ودمج تسليمه في فرع الأساس.
- **اقرأ بعد البداية المشتركة:** docs/design/specs/CAT-02_product_details.md (مواصفة المنتج، الأقسام ذات الصلة §3–4 و§11.2–11.7 و§13)؛ docs/design/CAT-01_CAT-02_UI_BUILD_SPEC.md (§2 و§7 و§10)؛ docs/implementation/CAT-02_product_details_analysis.md (§3–4 و§10–11، مع الالتزام بقاعدة مصدر الحقيقة في التحليل)؛ docs/decisions/CAT-02_decisions_log.md؛ docs/implementation/CAT-02_DEV03_client_integration.md؛ docs/backend/DATA_MODEL.md وdocs/backend/BACKEND_REQUESTS.md للأقسام والعقود التي يلمسها B-57؛ كود: catalog/products (data/domain/di/presentation)، catalog/di، core/foundation/quick_create، FormPageTemplate وUnsavedChangesGuard، app_di.dart، route_registry وroute_guards وkey_registry، وtest/architecture/*.
- **الهدف:** عقود ومخطط ملكية يتيحان لـP3–P13 العمل بالتوازي دون لمس ملف مشترك. لا واجهات مرئية سوى placeholders صادقة (AppEmptyState بمفتاح «قيد التنفيذ»، بلا أزرار).
- **نفّذ:**
  1. هيكل `lib/app/features/catalog/products/details/` بمجلدات: shared، shell، preview، wizard، basic، colors، sizes، variants، barcodes، descriptive، attributes، images، publish؛ لكل مجلد (عدا shared) domain/data/di/presentation(cubit،sections،localization).
  2. `details/shared/`: واجهة **ProductSection** (isDirty، dirtyChanges، validate() ← SectionIssue(sectionKey، fieldKey?، AppKey)، buildPayload() ← Map بمفاتيح B-57 للقسم، onSaved(applied)، discard())؛ **ProductSectionKey** {header،categories،genders،sizeGroups،sizes،colors،descriptive،attributes،variants،barcodes،productImages،colorImages}؛ **ProductDraftRegistry** (register/unregister/dirtyKeys/collect)؛ **ProductDraftCoordinatorCubit** (SaveStatus: idle/saving/saved/conflict/error + dirtyCount + issues + setBaseline): يستعمل use case DEV-03 ولا يكرره؛ يرسل الأقسام dirty فقط؛ expectedUpdatedAt كما استُلم دون إعادة تنسيق؛ لا إرسال مع issues حاجبة أو بلا dirty؛ بعد النجاح onSaved لكل قسم وتوزيع كل خرائط ID وgenerated\_barcode\_map، وتنفيذ storage\_cleanup\_paths بعد نجاح RPC، وخط أساس جديد وحدث SaveCompleted؛ ERP30 ← conflict مع بقاء التعديلات؛ بقية الأخطاء ← Failure ← AppKey مع sectionKey عند معرفته؛ **ProductDetailsEvents** (SaveCompleted، StatusChanged، VariantsChanged، ImagesChanged، BarcodesChanged)؛ **ProductPreviewHub** وشرائح مغلقة (Identity، Colors، Sizes، Variants، Images، Barcodes، StepStatus، Review)؛ **ProductDetailsScope** (productId، readOnly، canManage، أقسام كسولة تبقى حية: ensure(key، factory))؛ **ProductDetailsLocation** (tab، section، anchor؛ مفاتيح L2 الستة؛ غير صالح ← basic)؛ **ProductStage** وخريطة المراحل الخمس والمجموعات الثلاث للمرحلة 1 (UI spec §10)؛ **ProductBlockSpec** (id، tab، section، order، builder)؛ كل بيانات الأقسام تحفظ عبر B-57، ولا توجد خاصية باسم `appliesImmediately`.
  3. بلوكات placeholder بأسماء ومسارات ثابتة (الصنف ← المجلد ← المالك): 01.1 BasicInfoBlock ← basic ← P4؛ 01.2 CatalogPlacementBlock ← basic ← P4؛ 01.6 AdvancedSettingsBlock ← basic ← P4؛ 01.3 DescriptiveClassificationBlock وكذلك 01.4 MaterialsCompositionBlock ← descriptive ← P9؛ 01.5 TypeAttributesBlock ← attributes ← P10؛ 02.1 ColorPaletteBlock و02.2 AddColorBlock ← colors ← P5؛ 02.3 SizesSelectionBlock ← sizes ← P6؛ 03.1 VariantsBlock ← variants ← P7؛ 03.2 BarcodesBlock ← barcodes ← P8؛ 04.1 ImagesBlock ← images ← P11؛ 05.1 ReviewBlock ← publish ← P12؛ و**ProductPreviewColumn** ← preview ← P13 (يركّبه P3). وضع كل بلوك (يُحفظ مع التعريف / فوري) في ProductBlockSpec.
  4. لكل مجلد مالك: enum مفاتيح مبذور (قيمة واحدة على الأقل) ومسجَّل في key\_registry ضمن كتلة تعليق `// CAT-02 details`، ودالة `register<Owner>Di()` فارغة تُستدعى مرة واحدة من DI المنتجات.
  5. المسارات: `/catalog/products/new` و`/catalog/products/:id?tab=&section=` في ProductsRoutes وproducts\_go\_routes بصفحات placeholder؛ حارس المسارات: قراءة لأي authenticated (D-02-04) مع اختبار؛ تحقق من ربط onAdd/onRowTap في قائمة CAT-01 (push) وعودة الـquery.
  6. `docs/implementation/CAT-02_UI_CONTRACTS.md`: الأسماء النهائية، دورة حياة القسم، أمثلة استخدام، جدول الملكية. أضف إلى تحليل التنفيذ سطر إحالة فقط.
### P1 — تصحيحات وإضافات إلزامية من ملحق P1–P3

1. **المنسق (البند 2):** استبدل «يستعمل use case DEV-03 ولا يكرره» بـ: «يستدعي `SaveProductDefinitionUseCase` الموجود في `catalog/products/domain/use_cases`، ببناء `ProductDefinitionSaveCommand(productId, expectedUpdatedAt, payload)`. `expectedUpdatedAt` هو `DateTime` آخر `updatedAt` مستلم (من قراءة الرأس أو من `ProductDefinitionSaveResult`) يُمرَّر كما هو دون إعادة إنشاء أو تقريب؛ طبقة البيانات تحوّله. ممنوع إنشاء command/result/repository ثانٍ.»
2. **`ProductBlockSpec`:** أضف الحقول `titleKey` و`descriptionKey` و`badgeKey?` (AppKey) و`anchorId` (String ثابت) و`stage`. السبب: P3 يرسم إطار الكتلة (رقم `codeMono` + عنوان + وصف + شارة «يُحفظ مع تعريف المنتج») ولا يعرف أصحاب الكتل عناوين بعضهم. ازرع في enum كل مجلد مالك مفتاحَي عنوان ووصف لكل كتلة يملكها (نص مؤقت عربي/إنجليزي صادق مثل اسم الكتلة).
3. **المجلدات (البند 1):** أضف مجلد `pickers` (المالك P2؛ `presentation` فقط، مع `domain/data` اختياريين) وملحقاته: enum `PickersKeys` و`registerPickersDi()` بنفس نمط بقية المجلدات.
4. **الصفحات الـplaceholder (البند 5):** ضع `ProductWizardPage` في `details/wizard/presentation/pages/` و`ProductDetailsPage` في `details/shell/presentation/pages/`، وليكن `products_go_routes` يشير إليهما فقط. بهذا يستبدل P3/P4 المحتوى دون لمس ملف المسارات المجمّد.
5. **`ProductDetailsLocation.fromUri`:** `tab` ∈ {basic, colors, sizes, variants, details, review}؛ `section` ∈ {barcodes, images, descriptive, attributes}؛ `section` صالح يفرض `tab=details` حتى لو غاب `tab`؛ `tab` غير صالح ← `basic`؛ `section` غير صالح يُهمل. أضف `copyWith` و`toQuery()`، واختبر ذهاباً وإياباً.
6. **`readOnly/canManage` في `ProductDetailsScope`:** تُشتق من آلية الصلاحيات الموجودة في Core (انظر كيف تقرأها `brands` للتحكم بالإضافة)؛ لا تنشئ خدمة صلاحيات جديدة ولا صلاحية `catalog.view`.
7. **حد الأسطر:** حد 250 سطراً في `ui_quality_gate` ينطبق على pages/widgets/sections/dialogs فقط. لا تقسّم ملفات domain بلا سبب، ولا تضع منطقاً في ملف واجهة لتوفير الأسطر.

أضف `test/architecture/catalog_details_boundaries_test.dart`، بنفس أسلوب اختبارات `test/architecture` الموجودة (مسح ملفات بـ`dart:io`؛ انسخ بنية أحدها). يفشل عند:

- استيراد ملف داخل `products/details/<أ>/` من `products/details/<ب>/` (شقيق) ما لم يكن `<ب>` هو `shared`.
- استيراد أي ملف داخل `products/details/**` من `features/catalog/<ميزة غير products>/**` (brands، colors، categories…).
- استيراد ملف خارج `products/details/**` من `details/<مالك>/**` باستثناء `products/di/` و`products/presentation/routing/` (وهما نقطتا التركيب الوحيدتان).

هذا يحوّل شرط ADR-0004 وقاعدة «لا استيراد بين المجلدات المتجاورة» من مراجعة بشرية إلى بوابة CI، وهو مهم لأن `feature_imports_test` يعدّ `catalog` ميزة واحدة.

P1 لا يُعتبر مكتملاً إلا إذا:

1. CI أخضر (format ثم analyze ثم `flutter test` كاملاً) ولا ملف مولَّد ولا لمس لـ`pubspec`.
2. كل الأسماء في بند 2 موجودة بنفس الأسماء، وكل بلوك من الـ13 + `ProductPreviewColumn` مسجّل مرة واحدة (اختبار يفشل عند التكرار أو النقص).
3. `/catalog/products/new` و`/catalog/products/:id` يفتحان placeholder صادقاً؛ مستخدم القراءة فقط يدخل ولا يرى أزرار كتابة (اختبار الحارس).
4. اختبار الحدود (B.2) أخضر.
5. `CAT-02_UI_CONTRACTS.md` مكتمل (B.4).
6. لا يوجد اختبار أو نص يدّعي تحقق REST/JWT.
7. تقرير PR وفق §3 بند 8، ويتضمن قسماً صريحاً: «ما يحتاجه كل برومت P2…P16 من P1 وأين يجده».

- جدول «من يملك ماذا»: كل بلوك ← مجلد ← برومت مالك ← ProductSectionKey الذي ينشره ← StepStatusSlice الذي يملأه.
- دورة حياة القسم بالخطوات: `Scope.ensure(key, factory)` ← تحميل كسول ← `register` في الـRegistry ← `isDirty/validate/buildPayload` ← `onSaved(applied)` ← `discard()`.
- مثال أدنى كامل لقسم تجريبي (في الاختبارات، لا في الكود الإنتاجي) يبيّن كيف يسجّل المنفّذ قسمه وينشر شريحته للـHub.
- كيف تُضاف مفاتيح AppKey في مجلد المالك، وكيف يُركَّب الـbuilder في `ProductBlockSpec`.
- جدول الأخطاء: `Failure ← AppKey` مع `sectionKey/fieldKey` عند معرفتهما، وحالة ERP30 ← `conflict`.

P1 بحجمه الحالي (30+ نوعاً ومنسق وهيكل 12 مجلداً ومسارات وحارس وتوثيق) كبير على منفّذ بلا مُصرِّف وبحد 8 دورات CI. إن أردت تقليل مخاطره قسّمه إلى: **P1أ** (المجلدات، enums المفاتيح، دوال DI الفارغة، البلوكات placeholder، المسارات والصفحات والحارس، اختبار الحدود) و**P1ب** (النوعان المشتركان في `details/shared` كاملين: Section/Registry/Coordinator/Hub/Scope/Location/Stage + اختباراتها). P2 يبدأ بعد P1أ، وP3 يحتاج الاثنين. النص أعلاه صالح للصيغتين.

---

- **اختبارات:** registry (dirty/collect/تضارب مفاتيح)، coordinator (نجاح، ERP30، فشل، issues، لا dirty، color\_id\_map)، location، hub، تسجيل كل بلوك مرة واحدة، حارس المسارات.
- **ممنوع:** تعديل Core، بناء شاشات حقيقية، lookups (P2).

---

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
