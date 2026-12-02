# CAT-02 — برومتات تنفيذ الواجهة (متوازية، منفّذون بلا بيئة Flutter)

محدّث بتاريخ 2026-12-02 على أساس أحدث `vscode` (commit `e44757d0e31226f0a442917110e2358bd11ccccb`)؛ فرع العمل `integration/cat02-backend-sync`. قُرئ: AGENTS.md، مواصفة CAT-02 (R1–R13 وUI-01..05)، UI Build Spec، تحليل التنفيذ، سجل القرارات، دراسة QuickCreate، DEV-03، ARCHITECTURE\_RULES، CORE\_MAP، flutter-ci.yml، اختبارات test/architecture، وكود catalog/products.

## 1. ما وجدته في المستودع وأثره على الخطة

- Core للخطوة 1 جاهز (AppStepper، AppChipSelect، AppTabs.dirty، AppColorSwatch.split) ولا مستهلك له بعد.
- طبقة CAT-01 (قائمة المنتجات: data/domain/presentation ومسار بـquery params) موجودة فعلاً رغم قرار 2أ بتأجيلها ← لا نبنيها، نربط التنقل فقط. وحدة حفظ B-42 (DEV-03: command/result/repository/use case + DI) موجودة ← ننسّق فوقها ولا نكررها.
- غير موجود: `catalog/shared`، مجلد `details/`، مسارا `/new` و`/:id`، وأي مستهلك لـQuickCreate.
- B-42 محفوظ للتوافق؛ B-57 `save_product_definition_full` وB-60 trigger مطبقان ومختبران SQL على مشروع الاختبار `mgtkjmkaydqrugvhplci`. REST/JWT غير متحقق، فلا تدّعِ أن التكامل API-verified.
- CI: push إلى `merge/**` أو `integration/**` أو `vscode` ينسّق Dart ويدفع commit بوت `[skip ci]` ثم `analyze --no-fatal-infos` ثم `flutter test` كاملاً (بما فيه test/architecture). PR يفحص التنسيق دون إلزام. لا Flutter محلياً ← CI هو المُصرِّف الوحيد.
- `feature_imports_test` يعدّ `catalog` ميزة واحدة فلا يمنع الاستيراد بين catalog/products وcatalog/brands، لكن ADR-0004 وCAT-02 §1.1 يمنعانه ← يُفرض بالمراجعة وبنص البرومتات.
- **حُسم التعارض:** المتغيرات والباركود وmetadata الصور تُحفظ مع تعريف المنتج عبر زر الحفظ العام B-57. إنشاء المسودة ودورة الحياة منفصلان؛ رفع bytes إلى Storage يسبق RPC، ولا يعني حفظ metadata.

## 2. التسلسل والتوازي

| # | البرومت | الخطوة | يعتمد على | يتوازى مع |
| --- | --- | --- | --- | --- |
| P1 | العقود والهيكل التأسيسي | 3 (معماري) | — | P2 |
| P2 | Lookups والمنتقيات المشتركة | 2 | — | P1 |
| P3 | إطار الصفحة (Shell) | 3 | P1 | P4–P13 |
| P4 | المعالج W1/W2 + تبويب الأساسي | 3 | P1، P2 | P3، P5–P13 |
| P5 | الألوان البسيطة والمركبة | 4 و4ب | P1 | البقية |
| P6 | مجموعات المقاسات والمقاسات | 4 | P1 | البقية |
| P7 | المتغيرات (مولد، SKU، قائمة) | 5 | P1 | البقية |
| P8 | الباركود (يدوي، داخلي، مسح) | 5 | P1 | البقية |
| P9 | التصنيف الوصفي والخامات | 6 | P1 | البقية |
| P10 | الخصائص | 7 | P1 | البقية |
| P11 | الصور | 9 | P1 | البقية |
| P12 | المراجعة والنشر والأرشفة | 8 | P1 | البقية |
| P13 | المعاينة الحية وبطاقة الجاهزية | R1 | P1 | البقية |
| P14 | مصفوفة لون × مقاس | 5ب | P5، P7، P13 | P15 |
| P15 | طباعة ملصقات الباركود | آخر تسليم | P7، P8 | P14 |
| P16 | التحصين والإغلاق | 10 | الكل | — |

**الموجات:** 0 = P1 ∥ P2 (ادمجهما أولاً). 1 = P3…P13 معاً بعد دمج الموجة 0؛ وإن ضاق وقت مراجعتك فقسّمها: 1أ = P3،P4،P5،P6،P7 (أقصر طريق لشاشة قابلة للتجربة) ثم 1ب = P8…P13. 2 = P14 ∥ P15. 3 = P16. لكل برومت فرعه وPR مستقل؛ لا يتشاركون إلا العقود التي يسلّمها P1.

## 3. القواعد المشتركة (الصقها في أول كل برومت)

أنت منفّذ لجزء من واجهة CAT-02 (تفاصيل المنتج) في مشروع Flutter محاسبي (VAUDE ERP): Feature-first، GetIt + Cubit + Dio + Supabase. المرجع فرع `vscode`؛ اقرأ AGENTS.md أولاً ثم الوثائق التي يسمّيها برومتك. عند التعارض: القاعدة ← DATA\_MODEL ← CAT-02 §11–13 ← UI Build Spec. لا تخترع قواعد محاسبية أو منتجية.

1. **بيئتك:** لا Flutter ولا Dart محلياً (لا analyze ولا test ولا format ولا build\_runner). التحقق الوحيد هو GitHub Actions «Flutter CI».
2. **بروتوكول CI:**
   - افتح فرعاً من أحدث `vscode` باسم `merge/cat02-ui-<رقم>-<اسم>` (الدفع إلى merge/\*\* يشغّل تنسيقاً آلياً: بوت يدفع commit «style: apply Dart formatting \[skip ci\]»، فنفّذ `git pull --rebase` قبل أي push لاحق).
   - افتح PR (Draft) باتجاه `vscode`. لا تدمج ولا تدفع إلى vscode.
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

- **يعتمد:** لا شيء. **يتوازى مع:** P2. **يحجب:** كل ما بعده.
- **اقرأ:** CAT-02 §3–4 و§11.2–11.7 و§13؛ UI Build Spec §2 و§7 و§10؛ تحليل التنفيذ §3–4؛ DEV-03؛ كود: catalog/products (data/domain/di/presentation)، catalog/di، core/foundation/quick\_create، FormPageTemplate وUnsavedChangesGuard، app\_di.dart، route\_registry وroute\_guards وkey\_registry، test/architecture/\*.
- **الهدف:** عقود ومخطط ملكية يتيحان لـP3–P13 العمل بالتوازي دون لمس ملف مشترك. لا واجهات مرئية سوى placeholders صادقة (AppEmptyState بمفتاح «قيد التنفيذ»، بلا أزرار).
- **نفّذ:**
  1. هيكل `lib/app/features/catalog/products/details/` بمجلدات: shared، shell، preview، wizard، basic، colors، sizes، variants، barcodes، descriptive، attributes، images، publish؛ لكل مجلد (عدا shared) domain/data/di/presentation(cubit،sections،localization).
  2. `details/shared/`: واجهة **ProductSection** (isDirty، dirtyChanges، validate() ← SectionIssue(sectionKey، fieldKey?، AppKey)، buildPayload() ← Map بمفاتيح B-57 للقسم، onSaved(applied)، discard())؛ **ProductSectionKey** {header،categories،genders،sizeGroups،sizes،colors،descriptive،attributes،variants،barcodes،productImages،colorImages}؛ **ProductDraftRegistry** (register/unregister/dirtyKeys/collect)؛ **ProductDraftCoordinatorCubit** (SaveStatus: idle/saving/saved/conflict/error + dirtyCount + issues + setBaseline): يستعمل use case DEV-03 ولا يكرره؛ يرسل الأقسام dirty فقط؛ expectedUpdatedAt كما استُلم دون إعادة تنسيق؛ لا إرسال مع issues حاجبة أو بلا dirty؛ بعد النجاح onSaved لكل قسم وتوزيع كل خرائط ID وgenerated\_barcode\_map، وتنفيذ storage\_cleanup\_paths بعد نجاح RPC، وخط أساس جديد وحدث SaveCompleted؛ ERP30 ← conflict مع بقاء التعديلات؛ بقية الأخطاء ← Failure ← AppKey مع sectionKey عند معرفته؛ **ProductDetailsEvents** (SaveCompleted، StatusChanged، VariantsChanged، ImagesChanged، BarcodesChanged)؛ **ProductPreviewHub** وشرائح مغلقة (Identity، Colors، Sizes، Variants، Images، Barcodes، StepStatus، Review)؛ **ProductDetailsScope** (productId، readOnly، canManage، أقسام كسولة تبقى حية: ensure(key، factory))؛ **ProductDetailsLocation** (tab، section، anchor؛ مفاتيح L2 الستة؛ غير صالح ← basic)؛ **ProductStage** وخريطة المراحل الخمس والمجموعات الثلاث للمرحلة 1 (UI spec §10)؛ **ProductBlockSpec** (id، tab، section، order، builder)؛ كل بيانات الأقسام تحفظ عبر B-57، ولا توجد خاصية appliesImmediately..
  3. بلوكات placeholder بأسماء ومسارات ثابتة (الصنف ← المجلد ← المالك): 01.1 BasicInfoBlock ← basic ← P4؛ 01.2 CatalogPlacementBlock ← basic ← P4؛ 01.6 AdvancedSettingsBlock ← basic ← P4؛ 01.3 DescriptiveClassificationBlock وكذلك 01.4 MaterialsCompositionBlock ← descriptive ← P9؛ 01.5 TypeAttributesBlock ← attributes ← P10؛ 02.1 ColorPaletteBlock و02.2 AddColorBlock ← colors ← P5؛ 02.3 SizesSelectionBlock ← sizes ← P6؛ 03.1 VariantsBlock ← variants ← P7؛ 03.2 BarcodesBlock ← barcodes ← P8؛ 04.1 ImagesBlock ← images ← P11؛ 05.1 ReviewBlock ← publish ← P12؛ و**ProductPreviewColumn** ← preview ← P13 (يركّبه P3). وضع كل بلوك (يُحفظ مع التعريف / فوري) في ProductBlockSpec.
  4. لكل مجلد مالك: enum مفاتيح مبذور (قيمة واحدة على الأقل) ومسجَّل في key\_registry ضمن كتلة تعليق `// CAT-02 details`، ودالة `register<Owner>Di()` فارغة تُستدعى مرة واحدة من DI المنتجات.
  5. المسارات: `/catalog/products/new` و`/catalog/products/:id?tab=&section=` في ProductsRoutes وproducts\_go\_routes بصفحات placeholder؛ حارس المسارات: قراءة لأي authenticated (D-02-04) مع اختبار؛ تحقق من ربط onAdd/onRowTap في قائمة CAT-01 (push) وعودة الـquery.
  6. `docs/implementation/CAT-02_UI_CONTRACTS.md`: الأسماء النهائية، دورة حياة القسم، أمثلة استخدام، جدول الملكية. أضف إلى تحليل التنفيذ سطر إحالة فقط.
- **اختبارات:** registry (dirty/collect/تضارب مفاتيح)، coordinator (نجاح، ERP30، فشل، issues، لا dirty، color\_id\_map)، location، hub، تسجيل كل بلوك مرة واحدة، حارس المسارات.
- **ممنوع:** تعديل Core، بناء شاشات حقيقية، lookups (P2).
