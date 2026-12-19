# تقرير تنفيذ `fix/ui-catalog-final`

## بيانات التنفيذ

- المستودع: `AhmadKabawa/my_accounting_software`
- الفرع: `fix/ui-catalog-final`
- الفرع الأساس: `vscode`
- SHA البداية: `d2996f3d373a2135e745a808fb5bdc5686cc638b`
- SHA نهاية تغييرات الكود قبل تحديث هذا التقرير: `a9eab6901797ab05adf9da90d68076ddf12f4813`
- النطاق البرمجي: `lib/app/features/catalog/**` واختباراته فقط. لم تُعدّل ملفات Core أو pubspec أو migrations أو docs/archive.
- طريقة التحقق: قراءة GitHub ومراجعة diff؛ لم تُشغّل Flutter أو Supabase محلياً.

## ما نُفّذ

### F2 — collections
- فصل حالة التفعيل الفعلية عن حالة الفترة.
- عمود حالة التفعيل يستخدم `AppStatusBadge` عبر `collectionActivationBadge`.
- بقي عمود الفترة مستقلاً باستخدام `AppBadge`: القادمة info، الجارية success، المنتهية neutral.
- وحّدت البطاقة والـ grid في `_buildCollectionCard`.
- استبدلت `AppIcons.catalog` بـ `AppIcons.collections`.
- حُسبت قيمة الوقت مرة واحدة لكل بطاقة، مع تعليق يوضح تجنب اختلاف الحالة عند عبور منتصف الليل.
- أضيفت اختبارات لنبرات الفترة ولـ active/inactive badge. لم يُشغّل CI بعد.

### F3 — product types
- تأكد وجود `deleteItem` في Cubit و`delete` في Repository، لذلك لم يُلغَ الحذف.
- بقي `canDelete` المرتبط بـ `ProductType.canDelete`.
- أضيف `productTypeDeleteDisabledReason`: الاستخدام المجهول يعرض `ProductTypeFailureKeys.usageUnknown`، والاستخدام الموجود يعرض `ProductTypeFailureKeys.inUse`.
- أزيل `hideDeleteWhenCannotDelete` من الإعداد.
- أضيف اختبار مباشر للحالات الثلاث: قابل للحذف، مستخدم، واستخدام مجهول.

### F4 — تنظيفات ضمن الملفات التي جرى تدقيقها
- أزيلت `hideDeleteWhenCannotDelete` من إعداد categories.
- أزيلت `messageArgs` التي تعيد الاسم فقط من tags وcare instructions وcolors وcountries وfabric types وmaterials وseasons وsports وcollections.
- أزيلت grid builders من categories وgenders وunits وoption sets حيث لا يتضمن `viewModes` وضع grid.
- أُبقيت grid builders في البلدان وتعليمات العناية لأن الإعداد الافتراضي لـ `CrudListConfig` يتضمن grid.
- استُبدلت بعض قيم الاستخدام المجهول/الفارغ في colors وunits وfabric types وseasons بعرض الشرطة أو `CommonKeys.noValue`.
- لم يُدّعَ اكتمال التنظيف الشامل لكل ملفات الكتالوج؛ بقية النتائج موضحة في F6.

### F5 — catalog hub
- استُبدلت أيقونة التصنيفات بـ `AppIcons.categories`.
- البحث المحلي بالاسم والوصف كان موجوداً بالفعل؛ لم يُعد تنفيذه.
- أضيف اختبار يبحث بكلمة من الوصف ويتحقق من أيقونة التصنيفات.
- لم أضف إحصائيات لأنواع المنتجات: الموجود هو `ProductTypeStatsCubit` وليس UseCase إحصائيات قابل لإعادة الاستخدام، ويحمّل صفحات البيانات مباشرة. إنشاء مصدر إحصائي جديد يخالف القرار الافتراضي.
- بحثت عن ملفات السكربتات في شجرة المستودع؛ الموجود الوحيد `.github/workflows/flutter-ci.yml` ولا يشير إلى `catalogD`. أزيلت وسوم `[catalogD:begin/end]` من ملفات hub ذات الصلة.

### F6 — XF (تدقيق جزئي موثق)
- فُحصت مسارات العرض ذات الصلة في tags وsports وgenders وseasons وcare instructions وfabric types وmaterials وcountries وcategories وoption sets وcolors وunits وage groups.
- استُبدلت أيقونات catalog العامة المكتشفة بأيقونات الكيانات، بما فيها categories وgenders وmaterials وfabric types وseasons وunits وoption sets وcare instructions.
- حُوّل ColorStatusBadge إلى wrapper يستخدم `AppStatusBadge`.
- حُوّلت بطاقتا colors cards/grid من Column خام إلى `CrudCard`.
- حسّنت محررات colors وunits وage groups: حدود إدخال الاسم/الرمز حيث توجد قيود DB، `TextInputAction`، `AutofillHints` المناسبة، وفواصل md بين الحقول وlg بين قسمي محرر الألوان.
- لا أعتبر XF مكتملاً: لم يكتمل تدقيق كل محرر وكل عمود مقابل DATA_MODEL.md، ولم تُراجع كل حالات tooltip/Semantics، keyboardType، textInputAction، autofillHints، maxLength، وفواصل الحقول والأقسام. هذه البنود مدرجة صراحة أدناه.

## بنود لم تُنفّذ + السبب

### F1 — tags deleteDisabledReason (غير منفذ)
- `TagModel` و`TagsEndpoint.select` يعيدان فقط id/name/slug/is_active.
- `docs/backend/DATA_MODEL.md` يعرّف جدول tags دون product_count أو discount_target_count.
- `discount_targets.target_type` الحالي لا يتضمن tags، ولا يوجد إسقاط أو UseCase في العميل يثبت العددين.
- لذلك لا يمكن تطبيق الحالات الثلاث أو اختبارها دون اختراع بيانات. لم أغيّر سلوك الحذف الحالي.

### F6 — بقية XF
- التدقيق الشامل لكل الحقول والمحررات وأعمدة قاعدة البيانات لم يكتمل؛ يلزم إتمامه قبل اعتبار XF منجزاً.
- لم تُعدّل Core لتوفير APIs عرض أو أدوات لا تدعمها التواقيع الحالية.

## اكتشافات XF

1. ColorStatusBadge كان ينشئ AppBadge محلياً؛ أصبح يستخدم AppStatusBadge.
2. ColorCard وColorGridTile كانا يعيدان Column بدلاً من CrudCard؛ جرى توحيدهما مع CrudCard.
3. ظهرت قيم مجهولة أو فارغة بصيغ مختلفة؛ عولجت الحالات المكتشفة في الملفات المذكورة، لكن لا يُفترض أن كل الكتالوج أصبح موحداً.
4. بعض الأقسام لا تملك grid في viewModes رغم وجود gridBuilder؛ أزيلت من categories/genders/units/option sets. لم تُحذف من الأقسام التي تعتمد viewModes الافتراضي الشامل.
5. بعض معلومات DATA_MODEL لم تُطابق بالكامل مع كل الشاشات؛ لا أزعم اكتمال مراجعة الأعمدة.

## طلبات لجهات أخرى

- **B-34 — Backend:** توفير إسقاط موثوق للعلامات يتضمن productCount وdiscountTargetCount (أو عقد استعمال موثق ومكافئ)، مع توضيح صلاحيات القراءة وسلوك null. يجب أن يعكس العدد ارتباطات product_tags وأي أهداف خصم ذات صلة إن أضيف دعمها. لا تُفعّل الواجهة الحذف بناءً على تخمين.
- **إحصائيات أنواع المنتجات:** لا طلب RPC جديد في هذه المهمة؛ إن أُريد عرض إحصائية في Hub، يوفّر Backend/Domain UseCase معتمد أولاً بدلاً من إنشاء مصدر داخل الصفحة.
- **بقية XF:** يلزم استكمال مطابقة أعمدة الجداول والمحررات مع DATA_MODEL.md قبل الإغلاق النهائي.

## حالة CI

- Draft PR: https://github.com/AhmadKabawa/my_accounting_software/pull/35 نحو `vscode`.
- Run 46276968584: فشل Analyze بسبب استيراد AppDateText المفقود؛ أُصلح في commit `2017a205ac3067708e699ed0333bd2460fe0fbc0`.
- Run 46277105067: Analyze ناجح؛ أُلغي أثناء الاختبارات بعد دفع تغييرات إضافية.
- Run 46277448621: فشل Analyze بسبب const غير صالح في inputFormatters؛ أُصلح في commit `a9eab6901797ab05adf9da90d68076ddf12f4813`.
- Run 46277606345: Format check ناجح وAnalyze ناجح؛ `flutter test` كان قيد التشغيل عند تحديث التقرير.
- لا توجد نتيجة نجاح نهائية للاختبارات حتى الآن. لم تُشغّل أوامر محلية.

## تحقق يدوي بصري مطلوب من المستخدم

- RTL وLTR.
- الثيم الفاتح والداكن.
- هاتف، تابلت، وديسكتوب.
- collections: ظهور عمود حالة التفعيل منفصلاً عن الفترة، وصحة ألوان شارات الفترة.
- colors: بطاقات الألوان والشبكة، swatch، الاسم، الرمز، وHEX.
- catalog hub: البحث بالاسم والوصف، وظهور أيقونة التصنيفات.
- لا تعتبر المراجعة البصرية منفذة من خلال قراءة الكود أو CI.


## فحص Supabase — قراءة فقط (29-11-2026)

- المشروع الذي تم فحصه: `test vaude store with claude` (ref: `mgtkjmkaydqrugvhplci`، ACTIVE_HEALTHY). لم تُنفذ أي كتابة أو migration أو تغيير إعداد.
- أظهرت البيانات في وقت الفحص: `tags=0`، `product_tags=0`، `discount_targets=0`، `collections=0`، `option_sets=0`، `product_type_option_sets=0`، `products=4`. هذه أعداد لحظة الفحص.
- جدول `tags` يحوي name/slug/is_active فقط. توجد علاقة `product_tags(product_id, tag_id)`، لكنها لا تدعم ارتباطات tag بأهداف discount.
- جدول `discount_targets` يسمح حاليًا بالأنواع: product, variant, category, product_type, brand؛ tag ليس ضمن CHECK constraint.
- جدول `collections` يحوي name/code/description/image/start_date/end_date/is_active، والعلاقة `product_collections(product_id, collection_id)` موجودة.
- جدول `option_sets` يحوي selection_type single/multiple؛ وربطه بنوع المنتج عبر `product_type_option_sets`.
- سياسات RLS التي عُرضت لهذه الجداول تسمح بالقراءة للمستخدم authenticated (qual=true)، وتقيّد الكتابة عبر `erp.has_permission('masterdata.manage')` أو `catalog.manage` أو `pricing.manage` وفق الجدول. هذا ليس تقييمًا شاملاً للأمان.

### طلبات Backend المقترحة

1. **CAT-BE-01 — ربط tag بأهداف الخصم:** إضافة دعم tag كنوع target في `discount_targets` مع مراجعة القيود، التحقق من صلاحية target_id، واحتساب الاستخدام. السبب: constraint الحالي لا يسمح tag، فلا يمكن للواجهة حساب استخدام tag في الخصومات بأمان.
2. **CAT-BE-02 — إسقاط usage للعلامات:** توفير counts موثوقة للمنتجات المرتبطة عبر product_tags ولأهداف الخصم بعد دعمها، أو RPC/UseCase موثق يضمن نفس المعنى. السبب: schema tags لا توفر هذه الأعداد، ولا يجوز للواجهة استنتاجها أو محاكاة منع الحذف.
3. **CAT-BE-03 — سياسة الحذف عند الاستخدام:** بعد توفير usage counts، تحديد عقد موحد للحذف (منع/سبب واضح أو soft-delete) لضمان عدم كسر روابط المنتجات والخصومات. السبب: العلاقات وقيود FK لا توفر للواجهة وحدها حكمًا كاملاً.
4. **CAT-BE-04 — عقد نسخ Collections وOption Sets (مشروط):** لم يظهر في الفحص عقد نسخ موثق؛ لا أوصي باختراع نسخ client-side. يلزم تحديد transactional copy semantics والروابط المنسوخة والـ permissions إذا كانت ميزة النسخ مطلوبة. هذا طلب مشروط وليس نقصًا مؤكّدًا.

### ملاحظات أمنية خارج نطاق CAT (تحتاج مراجعة مستقلة)

- Advisor الأمن أظهر 4 views من نوع SECURITY DEFINER: `v_sale_items_costs`, `v_stock_movements_costs`, `v_purchase_items_costs`, `v_transfer_costs`. يلزم مراجعة تعريفاتها وامتيازاتها/RLS؛ التنبيه وحده ليس إثبات استغلال.
- Advisor أظهر 54 SECURITY DEFINER functions متاحة لـ authenticated. العدد تنبيه واسع وليس إثبات أن جميعها غير آمنة؛ يلزم فرز والتحقق من permission checks، search_path، صلاحيات EXECUTE ونطاق البيانات.
- Advisor أظهر أن حماية كلمات المرور المخترقة (Leaked Password Protection) غير مفعلة؛ يُطلب تقييم/تفعيل إعداد Auth بواسطة المسؤول.

**تأكيد:** هذه الطلبات والملاحظات موثقة فقط؛ لم أعدل Supabase ولا طبقت أي migration أو تغيير إعداد.


## متابعة CI وإصلاحات 29-11-2026

- Run 46277914012 انتهى بالفشل: 1751 اختبارًا ناجحًا و6 فاشلة. فشل Colors grid بسبب RenderFlex overflow (36px)، وفشل اختبار Categories parent-row لظهور Delete. كما فشلت 4 اختبارات Core في app_form_dialog/layout (خارج نطاق الفرع، ولم تُعدّل Core).
- إصلاح Categories: أعدت خيار hideDeleteWhenCannotDelete في إعداد الشاشة، لأن الاختبار يثبت أن صف الأب غير القابل للحذف يجب أن يخفي الإجراء المعتاد.
- إصلاح Colors: أعدت ColorCard وColorGridTile إلى layout Column السابق بدل CrudCard الذي تسبب على الأرجح في overflow؛ هذا الإصلاح لا يثبت بعد نجاح CI.
- commits إصلاحات: 3d4d4004490b3cc454bc70b0c290227c9ff7e276، 7dff637639f8babcce74338d66d313012241511b، a36a50670358408bd26132dbd64503f383f3c140.
- لم يثبت بعد نجاح إعادة CI على هذه الإصلاحات؛ لا تزال النتيجة pending/unverified.
- فشل Core الأربعة: mobile header action layout، desktop short-content wrapping، 800x400 landscape fixed sheet actions، short desktop fixed actions. خارج النطاق الحالي، ولم أغير Core.


## تدقيق إضافي للمحررات والمسافات — 29-11-2026

- أُعيد فحص AGENTS.md وCLAUDE.md وDATA_MODEL.md قبل تعديل العرض.
- رصدت مسافات صغيرة (sm) متكررة بين حقول Gender وSize Group وSize وSize System، وهي تسبب تكدس الحقول؛ رفعتها إلى md في هذه المحررات.
- محرر Collections كان يعرض حقول التواريخ والنص والصورة والحالة متتابعة دون فواصل؛ أضفت gap md بين الحقول لتجنب التصاقها.
- Category Editor كان يضع عنوان قسم الهوية مباشرة بعد تلميح parent؛ أضفت مسافة فصل lg.
- commits: b4b3e6a8b193e3ebed4c18325e635d05f2b0cf70 (genders)، b62aa69f43575a657f64f047a82a98e59a1b17b8 (size groups)، b89a4d71a1cdd090c3cd023047fd37dd0674f4cf (sizes)، cc9127e46c31127606cf1f27c20db991663fe053 (size systems)، d0e43a0e00c9e1dc5678b7702aab1987e0250352 (collections)، 85833814e8e8300febf28d6da0559d8d1b759157 (categories).
- هذه مراجعة/إصلاح موضعي للمحررات أعلاه، وليست ادعاء مطابقة كل حقول كل catalog table مع DATA_MODEL؛ لا تزال مراجعة columns/data model واختبارات editor spacing تحتاج CI ومراجعة إضافية.
- CI بعد SHA 85833814e8e8300febf28d6da0559d8d1b759157 غير متاح/لم يظهر run مرتبط بعد. لا يُعلن نجاح الاختبارات.
