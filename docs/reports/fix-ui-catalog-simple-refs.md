# fix/ui-catalog-simple-refs — تقرير التنفيذ

## النتيجة الحالية
بدأت تغييرات محدودة على الكود ورفعتها إلى الفرع، لكنها لا تغطي البنود B1–B7 كاملة. لا يُدّعى اكتمال الشاشات أو نجاح الاختبارات.

## أساس العمل
- الفرع: `fix/ui-catalog-simple-refs`
- الأساس: `vscode`
- SHA الأساس: `fe11d2cccc9a5259474fcfdf2fff875c56aeee4f`
- `AGENTS.md` و`CLAUDE.md` تمت قراءتهما والالتزام بحدود الميزات.
- تمت مراجعة سجل الفجوات Scope 1 (`CATALOG_SCOPE_1_POST_MERGE_GAPS.md`)، تقرير CI validation، وتقرير Scope 1 progress. لم يُعثر ضمن قائمة التقارير على تقرير منفصل باسم Brands/Units، لذلك لم أتمكن من التحقق منه بهذا الاسم.

## ما نفّذ جزئياً
- B1: استبدال عرض الوصف بـ ValueOrDash والتاريخ بـ AppDateText، تعطيل duplicate، وتمرير delete-disabled reason. يلزم استكمال بحث slug والوصف، وفلتر استخدام العلامات، رابط المنتجات، إخفاء slug في advanced، وتوثيق TODO للمراجع الخلفية.
- B2: إضافة canDelete من عدادات المنتجات والمكونات، وتطبيق حارس حذف في Cubit (يشمل العملية الجماعية). لم يكتمل عرض الفلتر أو فرز sort_order/usage أو العمود المنسق أو UI المعطّل مع السبب.
- B3: أزيل الاعتماد على خيار إخفاء الحذف deprecated، واستُخدم AppDateText لعرض تاريخ التحديث. لم يُستكمل sort متعدد الحقول أو بطاقة CRUD الموحدة أو سياسة delete disabled reason.
- B4: duplicate معطل في config. الاستخدام وحارس الحذف والبطاقة الموحدة لم تكتمل.
- B5: duplicate معطل في config. وصف ValueOrDash والحذف وCrudCard لم تكتمل.
- B6: تصحيح sortKey إلى `sort_order` واستخدام `AppIcons.genders` بدل أيقونة catalog العامة. لم تُوحد البطاقة ولم تُراجع مفاتيح empty/noResults.
- B7: لم تُضف اختبارات جديدة.

## القرارات الافتراضية/المتطلبات المتبقية
تم تعطيل النسخ في Brands/Tags/Sports. الحذف المعطّل مع السبب لم يكتمل لجميع الشاشات. لم تُغيّر الإحصاءات أو مسارات Core.

## طلبات Core
لم تُنفذ تغييرات Core. لم يثبت بعد أن كل APIs المطلوبة (CrudCard, AppStatusBadge, StatusFilterDropdown, AppDateText, ValueOrDash وAppIcons) مناسبة مباشرة لكل شاشة؛ يجب فحص التواقيع والمستخدمين قبل تعديل الميزات. أي نقص سيُسجل كطلب Core منفصل دون تجاوز نطاق هذا الفرع.

## إضافات الجولة الأخيرة\n- B3 Units: توحيد عرض تاريخ التحديث عبر `AppDateText` وحذف استخدام `hideDeleteWhenCannotDelete` deprecated.\n- B6 Genders: تحديث sort key إلى `sort_order` وأيقونة الجنس إلى `AppIcons.genders`.\n\n## التحقق
- لم يُشغّل dart format.
- لم يُشغّل flutter analyze.
- لم يُشغّل flutter test.
- لا توجد بيئة Flutter محلية ضمن هذه العملية، ولم تُطلب أو تُنفذ أوامر تشغيل التطبيق.
- لم يُفحص CI لهذا الفرع بعد؛ إنشاء الفرع/التقرير لا يشغّل CI بالضرورة.

## حدود هذه الجولة
تُرفع تعديلات جزئية فقط؛ لم يتوفر تحقق تشغيل/تنسيق محلي، وتبقى التعديلات المتبقية والاختبارات مطلوبة قبل اعتبار المهمة مكتملة.


## متابعة تنفيذ إضافية
- Genders: استبدال البطاقتين المكررتين ببنية `CrudCard`، إضافة وصف مستقل لحالة empty/no-results، وربط سبب منع الحذف مع `sizeGroupCount` (in-use).
- Units: استخدام `CrudCard` موحد للمعلومات الأساسية والنوع والاستخدام والحالة، وتعيين سبب تعطيل الحذف عند تعذر إثبات الاستخدام.
- Sports: استخدام `ValueOrDash` للوصف الاختياري. لم يُضف حارس حذف لعدم وجود usage count في نموذج `Sport` المتاح.
- Colors: منع تكرار اللون في الواجهة، ربط `canDelete` وسبب تعطيل الحذف، وحماية حذف الفردي والجماعي في Cubit بحيث لا يتم الحذف عندما تكون counts غير صفرية أو غير معروفة.
- Brands: لم تُنفذ فلاتر with/without-products أو البحث الموسع لأن query الحالي لا يدعمها ولم يتم تأكيد عقد backend.
- Colors: لم تُنفذ فلاتر used/unused أو روابط usage لأن query/router contracts غير مؤكدة.
- Tags: usage count غير موجود في entity الحالي؛ لم يتم اختلاق بيانات أو اعتماد حذف مبني على count غير متوفر.
- Tests/CI: لا تزال غير منفذة/غير مفحوصة في هذه الجولة بسبب عدم توفر تشغيل محلي.

## مطابقة إضافية مع وثائق قاعدة البيانات — 2026-11-28

تمت مراجعة مواصفات CAT-07 المشتركة، مواصفة إثراء الماركات، مواصفات الألوان والوحدات، وصفة CRUD، وتحليل المحرك وطلبات Backend مقابل المصدر الفعلي.

### نتائج مهمة تمنع اختلاق سلوك غير متحقق
- **Brands / B-10:** وثائق Backend تسجل RPC `brand_stats()` منفذة وتعيد `with_products` و`without_products` وبيانات الأكثر استخداماً. لكن مواصفة إثراء الماركات تنص صراحة على أن دلالات PostgREST/RLS للعدادات لم تُتحقق حياً، ولذلك يجب إخفاء مؤشرات وفلاتر وجود المنتجات إلى حين التحقق، مع الإبقاء على عمود `products(count)` القديم كما هو.
- **Colors / B-20..B-22:** الوثائق تسجل `color_stats()` و`v_color_usage` كمنفذين، لكن `security_invoker` يجعل الأعداد خاضعة لرؤية RLS للمستدعي؛ التحقق بحساب read-only وطلبات PostgREST الفعلية ما زال غير مثبت. لا يجوز بناء فلاتر أو مؤشرات used/unused على افتراض أن الأعداد كاملة.
- **Units:** الاستخدام مركب من `product_variants(count)` و`attributes(count)`. المصدر الحالي يطلب تضمين الاستخدام، ويعيد المحاولة بإسقاط أساسي إذا رفض PostgREST التضمين، وتصبح قيمة الاستخدام مجهولة؛ Cubit يمنع الحذف عند الاستخدام المجهول أو الموجب. البحث والفلتر بالنوع موجودان بالفعل، والفرز حسب الاسم هو ما تسنده المواصفة الحالية.
- **Tags وSports:** لا يوجد في الـEntities الحالية عداد استخدام صالح لتقرير الحذف مسبقاً. لا نضيف عدادات وهمية ولا نحذف دون الاعتماد على FK/رفض الخادم؛ يلزم عقد usage موثق ومتحقق قبل بناء واجهة تعطيل للحذف حسب العدد.
- **CRUD:** الوصفة تلزم إبقاء الفلاتر والفرز والعمليات الخاصة داخل الـFeature config/Cubit، وعدم بناء محرك موازٍ أو تعديل Core ضمن هذا النطاق.

### تعديل هذه الجولة
- أخفيت بطاقتي «ماركات لديها منتجات» و«ماركات بلا منتجات» من `BrandStatsBar` مؤقتاً، لأن المواصفة التنفيذية لإثراء الماركات تصنفهما NOT_VERIFIED بالنسبة إلى RLS/PostgREST. بقيت بطاقات الإجمالي/النشط/الموقوف قابلة للتصفية.
- حدّثت اختبار `brand_stats_bar_test` ليطابق ثلاث بطاقات ظاهرة بدلاً من خمس.
- لا يعني وجود RPC في ملف Backend Requests أن التحقق الحي من دلالات RLS قد اكتمل.

### التحقق والقيود
- Commit: `529bcf3c4f9b0912dea014866d6d453ca464f9d2`.
- لم يُشغّل `dart format` أو `flutter analyze` أو `flutter test`؛ لا توجد بيئة Flutter/Supabase في هذه العملية.
- لا توجد نتيجة CI مثبتة لهذا الـcommit في هذا التقرير.

## متابعة استكمال الفجوات — 2026-11-28 (الجولة التالية)

### الألوان: تصحيح عرض إحصاءات الاستخدام
- وثائق `BACKEND_REQUESTS.md` تثبت وجود `color_stats()` و`v_color_usage`، لكنها تنص أيضاً على أن أثر RLS على أعداد مستخدمي القراءة لم يُختبر. لذلك وجود الدالة والـView لا يكفي لإظهار used/unused على أنها أعداد كاملة.
- أزلت بطاقتي `used` و`unused` من `ColorStatsSection` مؤقتاً، وأبقيت الإجمالي/النشط/الموقوف فقط.
- أضفت اختبار Widget يؤكد ظهور ثلاث بطاقات lifecycle فقط حتى لو احتوت استجابة الإحصاءات على قيم used/unused.
- لا يزال عمود الاستخدام التفصيلي يعرض «غير متاح» عندما لا يمكن قراءة صف الاستخدام، ولا يُسمح بالحذف إذا كانت الأعداد مجهولة أو موجبة.

### تأكيد ما هو مكتمل فعلاً من الفجوات السابقة
- بحث Brands الحالي ينفذ بالفعل `name.ilike` و`slug.ilike` على الخادم مع escaping؛ لا حاجة لإعادة تنفيذه.
- عمود عدد المنتجات في Brands موجود بالفعل ويقرأ من `products(count)` كما تطلب مواصفة الإثراء. بطاقتا with/without products فقط مخفيتان إلى حين التحقق الحي، ولا ينبغي حذف العمود/شارة الهاتف.
- Units تدعم البحث بالاسم والرمز، فلتر الحالة والنوع، والفرز بالاسم؛ هذا هو عقد المواصفة. لا نضيف فرزاً حسب usage أو symbol من دون أن تنص عليه المواصفة.
- لا نضيف تنقلاً من أعداد استخدام الألوان إلى صفحات منتجات/مكونات غير داخلة في نطاق هذه الميزة؛ لا توجد وجهة موثقة معتمدة في هذا الفرع.

### Commit
- `214da4385784119a9a5b58bf9fad00adc07b16ac` — إخفاء إحصاءات استخدام الألوان غير المتحقق منها وإضافة اختبار Widget.

### التحقق
- لم تُشغّل اختبارات Flutter أو التنسيق أو التحليل.
- لا توجد GitHub Actions runs لهذا الفرع في آخر فحص سابق؛ لا يُدّعى نجاح CI.

## متابعة حواجز الحذف ورسائلها — 2026-11-28

- **Units:** فحص الاستخدام الفردي والجماعي موجود في `UnitsListCubit.beforeDelete`؛ يرفض الاستخدام الموجب برسالة `inUse`، والمجهول برسالة `unknownUsage`. واجهة CRUD تعرض الآن تفسيراً عاماً صحيحاً للحالتين بدلاً من إظهار «غير متاح» حتى عندما يكون الاستخدام معروفاً وموجباً.
- **Colors:** `canDelete` لا يسمح بالحذف إلا إذا كان عددا المنتجات والمكونات معروفين ويساويان صفراً. الحذف الفردي والجماعي يمران عبر `_deleteIfUnused`. غُيّرت رسالة تعطيل الحذف لتشرح حالة الاستخدام المعروف أو المجهول معاً.
- **Tags / Sports:** DATA_MODEL يثبت FK من `product_tags.tag_id → tags` ومن `product_sports.sport_id → sports` من دون cascade على جهة المرجع؛ لا يوجد usage count في الـEntities أو إسقاط القائمة. لذلك تبقى قاعدة البيانات صاحبة قرار الرفض عند وجود مرجع، ولا نضيف عدادات أو روابط وهمية. ما يزال مطلوباً اختبار PostgREST الفعلي ورسالة UX مخصصة لخطأ FK إن لم يكن ExceptionMapper الحالي يعرض رسالة مفهومة.
- **التعديل:** مفاتيح ترجمة خاصة بالميزتين وربطها بـ`deleteDisabledReasonKey` فقط؛ لم يتغير Core أو مخطط القاعدة.
- **Commit:** `7b3eda17b6c53f109cfe3412cbc6bddde00f90af`.

### ما بقي غير قابل للإثبات من بيئة GitHub-only
1. اختبار أثر RLS على `brand_stats()`, `color_stats()`, `v_color_usage`, `products(count)`, `product_variants(count)` و`attributes(count)` بحسابات فعلية.
2. اختبار PostgREST لعلاقات embedded counts وأخطاء FK وRLS.
3. تشغيل `dart format`, `flutter analyze`, والاختبارات، ثم الحصول على GitHub Actions run ناجح.
4. اختبار الواجهات عبر أحجام الشاشة واللغتين والثيمين.
هذه بنود تحقق وليست مبرراً لاختراع بيانات أو تجاهل قيود RLS/FK.

## متابعة تنفيذ النواقص القابلة للحسم من الكود — 2026-11-29

### B1 — Brands
- نقل حقل `slug` إلى قسم `Advanced` قابل للطي، مع إبقاء التوليد التلقائي والتحرير اليدوي وإعادة التوليد.
- وسّعت البحث الخادمي ليشمل `name` و`slug` و`description` مع نفس escaping.
- تأكدت اختبارات الإعداد من تعطيل duplicate، ومنع الحذف عندما يكون `productCount` موجباً أو مجهولاً، وبقاء `showCount` مفعلاً.
- لا يزال فرز عدد المنتجات وفلتر with/without-products غير منفذين: لا توجد دلالة PostgREST/RLS متحققة تضمن اكتمال العدادات. لا أستبدل ذلك بفلترة محلية على صفحة paginated.
- لا يوجد مسار قائمة منتجات في شجرة المسارات الحالية يمكن تمرير brand filter إليه؛ لذلك لم أجعل عداد المنتجات رابطاً شكلياً.
- حذف الماركة لا يحذف كائن شعار التخزين؛ هذا يحافظ على سلامة الملفات المشتركة. ما يزال إثبات الاستخدام عبر `discount_targets` و`price_rules` يتطلب Backend view/contract غير متوفر ضمن هذا النطاق.

### B2 — Colors
- أضفت عمود `sort_order` وربطت مفتاح الجدول باسم عمود قاعدة البيانات. يقبل محلل الفرز كلاً من مفتاح FilterBar (`order`) وعمود DB (`sort_order`).
- بطاقات `used/unused` وروابط الاستخدام لا تزال مخفية/مؤجلة لأن `color_stats()` و`v_color_usage` خاضعتان لـRLS ولم يثبت أن أعداد المستخدمين كاملة. لم أضف drag reorder.

### B3 — Units
- استبدلت حالة النص بـ`AppStatusBadge` في جدول البطاقات والشبكة، وأبقيت `CrudCard` و`AppDateText` و`CommonKeys.updatedAt`.
- فعّلت bulk selection وربطت bulk activate/deactivate/delete بالعمليات الموجودة في `UnitsListCubit`، وأضفت مفاتيح ترجمتها.
- أضفت اختباراً مباشراً لـ`UnitsListCubit.beforeDelete` لحالات usage المجهول والموجب والصفر.
- أبقيت الفرز حسب الاسم فقط وفق العقد الحالي لمواصفة الوحدات؛ لا أضيف فرز usage على بيانات paginated.

### B4 / B5 — Tags وSports
- وحّدت card/grid presentation على `CrudCard`، وحالة السجل على `AppStatusBadge`، وأبقيت duplicate معطلاً.
- أظهر Sports عمود `sort_order` قابلاً للفرز، ويستخدم وصفه `ValueOrDash` في الجدول ويظهر في معلومات البطاقة.
- تصحيح مهم للتقرير السابق: تحويل SQLSTATE `23503` إلى `TagInUseFailure` و`SportInUseFailure` كان موجوداً بالفعل في Repository؛ أضفت اختبارات تثبته. لم أضف `canDelete` مسبقاً لأن نماذج Tags/Sports وإسقاط القائمة لا يحتويان usage count؛ الحذف يظل محكوماً بقيود FK ويعرض رسالة in-use عند رفض الخادم. يلزم Backend usage contract إذا أريد تعطيل الزر قبل المحاولة.

### B6 — Genders
- وحّدت فرز عمود الجدول على مفتاح DB `sort_order` مع دعم parser لمفتاح FilterBar `order`، وأبقيت `AppIcons.genders` و`CrudCard`.
- عطّلت duplicate صراحة، وجعلت سبب تعطيل الحذف يوضح الاستخدام الموجب أو تعذر التحقق منه.
- `gridBuilder` موجود في `CrudDataSection` كوسيط مطلوب من Core، لكن شاشة Genders لا تعرض وضع الشبكة ضمن `viewModes`؛ لا يتاح للمستخدم.

### اختبارات أضيفت/حدّثت
- تصحيح اختبار Brands الذي كان يتوقع duplicate=true رغم أن config يعطله.
- تغطية canDelete في Brands/Colors/Units/Genders، ومفتاح فرز `sort_order` في Colors/Genders/Sports، وbulk flows للوحدات، وتحويل FK 23503 في Tags/Sports.
- أضيفت اختبارات إعدادات Tags/Sports واختبار Cubit مباشر لحارس حذف Units.

### Commits هذه المتابعة
- `1c5def0faa18265854dcf7c24e9756c480d88319` — إصلاح مفاتيح فرز DB وتوحيد بطاقات Tags/Sports.
- `7de16708c08eb1b0281b43e1285c90eb81fb9f2e` — اختبارات الفرز والحذف وduplicate.
- `2ed5abb71793b185e2b20553fb47657c6e9146ff` — AppStatusBadge وbulk للوحدات، Tags/Sports، وسياسة Genders.
- `d384c0eea2d3fecf7c4f5309b1264abaeee0005a` — Advanced slug وبحث الوصف للماركات.
- `f05d39912ab70999a5ae5085915e1f854cdc62ab` — اختبار bulk وحارس حذف Units.
- `c484dca520eff323be20dfb4ace440a815ff3ef6` — AppStatusBadge في شبكة Units.
- `1d2d290c73608c05e392d310c0f84c2d83e62f4b` — اختبارات حراس حذف Units/Genders.

### CI والتحقق
- لم تُشغّل Flutter أو Supabase محلياً، ولم أَدّع نجاح أي اختبار.
- فحص GitHub Actions لهذا الفرع أعاد صفر runs. السبب واضح في `.github/workflows/flutter-ci.yml`: push workflow لا يستهدف هذا الفرع؛ يستهدف فقط `merge/**` و`integration/**` و`vscode`، إضافة إلى `pull_request` و`schedule` و`workflow_dispatch`. لم أفتح PR أو أغيّر إعدادات CI.
- تبقى اختبارات Flutter، التنسيق والتحليل، واختبارات PostgREST/RLS الحية، ومصفوفة RTL/LTR والثيمات والأحجام غير منفذة.

## الحالة
العمل البرمجي الممكن ضمن قيود GitHub-only تقدم، لكنه **ليس مكتملاً بالكامل**. الفلاتر/العدادات التي تعتمد على دقة RLS، usage counts غير الموجودة في Entities، أو روابط/عقود Backend غير مثبتة بقيت مؤجلة ومذكورة أعلاه؛ لا تُعامل كمنفذة.

### تدقيق نهائي إضافي
- جعلت شاشة Genders تستخدم دالة بناء واحدة لـ`CrudCard` في وضعي cards/grid؛ وضع grid غير متاح للمستخدم حالياً لأن `viewModes` لا يتضمنه، لكن `CrudDataSection` في Core يتطلب callback للشبكة.
- أضفت تغطية مباشرة لـ`Gender.canDelete` من خلال إعداد CRUD، وأصلحت import نوع الاستعلام في اختبار فرز Genders.
- أسماء اختبارات Units تعكس الآن أن bulk actions مفعلة وليست معطلة.
- Commit إضافي: `d23f2ae140384081d9dac302d9aa655ba8ccba16`، `2226c7a34e7c3b64707af7aaee5bff6432724da6`، `7c7f1c61dd83e775a7286d0908c1ce48864e485a`.
- آخر HEAD قبل هذا التحديث: `7c7f1c61dd83e775a7286d0908c1ce48864e485a`.


## تدقيق Supabase للقراءة فقط — 2026-11-29

**النطاق:** المشروع النشط `mgtkjmkaydqrugvhplci`، PostgreSQL 17. تم تنفيذ استعلامات SELECT على كتالوج PostgreSQL والسياسات والتعريفات وملخصات العدّ فقط. لم تُنفّذ أي كتابة أو migration أو تعديل إعداد Auth/Storage/RLS.

### ما ثبت من المخطط الحي

- 121 جدولاً في schema `public` مفعّل عليها RLS؛ لم يظهر جدول RLS-enabled بلا سياسة.
- سياسات SELECT على `brands`, `products`, `colors`, `product_color_components` تسمح للمستخدم `authenticated` بالقراءة (`USING true`).
- `brand_stats()` و`color_stats()` SECURITY INVOKER؛ EXECUTE لـ`authenticated` فقط، وليس لـ`anon`.
- `v_color_usage` عليها `security_invoker=true`؛ SELECT لـ`authenticated` وليس لـ`anon`.
- `product_tags.tag_id` و`product_sports.sport_id` لهما FK إلى Tags وSports. سياسات القراءة على جدولي الربط تسمح بـSELECT للمستخدم المسجّل.
- `products.brand_id` و`price_rules.brand_id` لهما FK إلى Brands. بالمقابل `discount_targets.target_type` يقبل `brand` لكن `target_id` لا يملك FK إلى Brands؛ وهذا يترك فجوة مرجعية polymorphic محتملة.
- CHECK `units_unit_type_check` موجود فعلاً ويقبل `weight,length,volume,piece`؛ B-30 لا يحتاج migration.
- لا توجد كتابة إلى بيانات الكتالوج أو المخطط خلال هذا التدقيق.

### تحذيرات أمنية تحتاج قرار Backend

- Security Advisor أظهر 4 Views SECURITY DEFINER: `v_sale_items_costs`, `v_stock_movements_costs`, `v_purchase_items_costs`, `v_transfer_costs`. تعريفاتها تحتوي فحوص `costs.view` والوصول للفرع/المستودع، و`anon` لا يملك SELECT؛ يلزم اختبار سلبي بحسابات حقيقية قبل تقرير تغييرها.
- Security Advisor أظهر 54 دالة SECURITY DEFINER قابلة للتنفيذ من `authenticated`. كثير منها يحتوي `require_perm` أو wrappers محمية، لذا لا نعتبرها ثغرة مؤكدة؛ أُضيف B-37 لتصنيف كل دالة واختبار صلاحياتها وعدم سحب الصلاحيات جماعياً.
- Leaked Password Protection في Supabase Auth معطّل؛ أُضيف إلى B-37 ليقرره مالك المشروع/فريق Backend.

### ما بقي غير مثبت

- لم تُنفّذ طلبات GET/RPC فعلية عبر PostgREST باستخدام JWT لمستخدم read-only؛ فحص SQL الإداري لا يثبت HTTP response أو schema cache.
- لم تُختبر صلاحيات Storage بالرفع الفعلي.
- لم تُشغّل اختبارات Flutter أو CI في هذه الجولة.

### انعكاس النتائج على الواجهة

- أضيفت بطاقتا Brands (with/without products) وبطاقتا Colors (used/unused) كعناصر معلوماتية غير قابلة للنقر، وتعرض `—` مع «قريباً» إلى حين نجاح B-36.
- قيمة استخدام Colors غير المعروفة أصبحت `—` بدلاً من «غير متاح»، كما أصبحت شارة عدد منتجات Brand المجهول وقيمة استخدام Units غير المعروفة تعرض `—` بدلاً من نصوص «غير متاح/غير معروف».
- أضيفت طلبات Backend B-34 إلى B-37 إلى `docs/backend/BACKEND_REQUESTS.md`، وربطت كل مهمة UI/حماية بعقدها واختبار قبولها.

### Commits

- UI placeholders: `52760c307e677764085b88a6cb1e9dbc78e95ac1`.
- تحديث طلبات Backend والتقرير: `3859503b84fbd3b1b4d90d50226d061ea17eaa38`.

### حارس حذف Brands عند غياب بيانات أهداف الخصم

- أضيف `Brand.discountTargetCount` nullable، وأصبح `Brand.canDelete` يشترط `productCount == 0` و`discountTargetCount == 0` معاً.
- `BrandsListCubit.beforeDelete` يمنع الحذف الفردي والجماعي عند غياب أي من العدّين أو وجود مرجع؛ لا يُفترض أن `product_count = 0` يثبت عدم وجود هدف خصم.
- لا يرسل Flutter قيمة `discountTargetCount` حالياً لأن Supabase لا يوفر عقداً موثقاً لها؛ لذلك سيبقى حذف الماركات معطلاً إلى أن ينجز B-34 عقد الحماية/الاستعلام. الإيقاف يظل متاحاً.
- Commit التنفيذ: `30315369517499517ad8f97fa0149d103d9cc70f`؛ أعيد تثبيت التغيير ضمن شجرة الفرع الحالية بعد تحديث ملفات الواجهة اللاحق.

- توسعة B-36 تشمل الآن إثبات تضمين `product_variants(count),attributes(count)` في Units، والتحقق من fallback إلى base select عند HTTP 400؛ الاستخدام المجهول يظهر `—`.
- Commit عرض `—` عند جهل استخدام Units: `3d07cd512de93de667abd8ea7efe0d2769c597f3`.
- Commit تثبيت واستعادة طلبات Backend وحارس حذف Brands معاً في شجرة الفرع الحالية: `16109b10e459f9cbc45109daa6f90cf0fa3833cf`.
- فحص GitHub Actions للكوميت `16109b10e459f9cbc45109daa6f90cf0fa3833cf` أعاد `workflow_runs: []`؛ لا توجد نتيجة CI لهذه التعديلات.

- Commit تحسين ترتيب حارس الحذف لتمييز المرجع المعروف عن الاستخدام المجهول: `c7b0f9c5b2280e356928a41cff27bc7c7becad01`.
