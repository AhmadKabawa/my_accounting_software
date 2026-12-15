# CAT-02 — تفاصيل المنتج (الموديل) وإنشاؤه

| البند | القيمة |
|---|---|
| الرمز | CAT-02 |
| الحالة | مواصفة قرارات موحدة — 2026-12-02؛ لا تعني اكتمال تنفيذ Flutter أو تحقق REST/JWT |
| المسار | /catalog/products/new و/catalog/products/:id?tab=<name> |
| موقع الملف الرسمي | docs/design/specs/CAT-02_product_details.md |
| المنصة | ويب متجاوب: 360/600/900/1200 |
| المراجع | V1_SCOPE، سيناريوهات S07/S08/S46/S48/S49/S51/S53/S54/S55/S56، A4، OPEN_DECISIONS، BACKEND_REQUESTS، DATA_MODEL، CORE_MAP، ARCHITECTURE_RULES، ADR-0004، CAT-01، SCREEN_BUILD_PLAYBOOK |

## فهرس المحتويات
- الجزء أ — مرجع الواجهات (§1).
- الجزء ب — القرارات النهائية والمؤجلة (§2).
- الجزء ج — خريطة التنفيذ وقواعد عدم إعادة البناء (§3).
- الجزء د — الحفظ الشامل (§4).
- الملاحق: التحقق الحي (§5)، فجوات Core (§6)، تغطية الحقول (§7)، ما لم يتحقق (§8)، المراجع العامة (§9).

## 0. الملخص ومصدر الحقيقة

المنتج هو الموديل؛ ما يباع ويخزن هو المتغير. ينشأ المنتج كمسودة عبر معالج خطوتين، ثم تستكمل بياناته في التبويبات. تفاصيل الحقول والجداول في الملحق §7؛ لا تكرر في وصف الواجهات.

أهم ما كشفه فحص القاعدة (DATA_MODEL) ويغيّر التصميم عمّا في السيناريوهات وحدها:

1. **الوراثة مقاسات النوع ليست آلية في القاعدة.** لا trigger على `products` ينسخ `product_type_size_groups` إلى `product_size_groups` / `product_sizes`؛ الواجهة هي التي تنسخ. **والمجموعة الافتراضية للنوع تتحدد بالنوع + الجنس**، والجنس يُخزَّن في `product_genders` (جدول الوصف S51). فالجنس يلزم قبل المقاسات (D-02-6).
2. **المتغير مقيَّد بمفاتيح مركّبة:** `(product_id, size_id) → product_sizes` و`(product_id, product_color_id) → product_colors`. لا متغير بمقاس غير موجود في `product_sizes`، ولا يُخفى مقاس/لون له متغيرات (FK يمنع). `variant_key` يحسبه trigger (`trg_pv_variant_key`)، ولا يُرسل من العميل **[يُتحقق]**.
3. **`size_id` و`product_color_id` يقبلان NULL:** منتج بلا ألوان أو بلا مقاسات أو بلا الاثنين ممكن (متغير واحد). السيناريوهات لا تتناول هذه الحالة (§5.5).
4. **نسب اللون المركّب ونسب الخامات مفروضة في القاعدة** بـ triggers (`trg_check_color_components`, `check_materials_total`) وليست تحققاً واجهياً فقط كما تقول السيناريوهات. أي إدخال تدريجي صف بصف قد يُرفض **[يُتحقق]**، ومن ثم الإدخال الجماعي بطلب واحد، والاستبدال يحتاج RPC (§25، B-38).
5. **`products.slug` بلا CHECK للصيغة** (على عكس `brands` و`categories` بعد `cat07_04c`)، لكن `Slug.from` لا ينقل العربية إلى لاتينية، والأسماء عربية: يلزم قرار (D-02-1).
6. **جدولا `attributes` و`product_type_attributes` كانا فارغين** عند آخر فحص موثق (2026-11-16، قرار-74): لا يمكن اختبار ERP27/ERP28 ولا تبويب الخصائص قبل بذر بيانات.
7. **صلاحية القراءة:** RLS تسمح لأي `authenticated` بقراءة المنتجات، لكن حارس المسارات الحالي يقبل `catalog.manage` أو `masterdata.manage` فقط، وAUDITOR يملك الاثنتين `لا`؛ والبند مفتوح في B-33 (`catalog.view` غير معتمدة) وD-01-2.


**مصدر الحقيقة:** القاعدة ثم DATA_MODEL ثم السيناريوهات وفق قرار-51. فحص DEV-03 على مشروع الاختبار بتاريخ 2026-11-30 أثبت تطبيق B-42 واختبارات SQL المحددة فقط؛ لا توجد اختبارات REST/JWT، ولا يُعد ذلك إغلاقاً لـV1..V16. V2/V3/V4/V13 لها تغطية SQL جزئية موثقة في BACKEND_REQUESTS §B-47 وDATA_MODEL §16؛ تبقى بوابات API/JWT مفتوحة.

## الجزء أ — مرجع الواجهات

### 1. مرجع الواجهات الثابت

لكل واجهة صف واحد بالأعمدة نفسها. H وW1/W2 وT1..T9 وN1..N6 معرفات ثابتة؛ لا تكرر تفاصيل الحقول خارج الملحق §7 ولا قواعد الحفظ خارج §4.

| المعرّف | الغرض والسيناريو | البيانات | الحقول والتحقق | الإجراءات (الحفظ) | الحالات والأخطاء | المكونات | الاستجابة والاتجاه | الاختبارات | الخطوة |
|---|---|---|---|---|---|---|---|---|---|
| H | رأس ثابت وشريط حفظ لكل منتج مفتوح؛ يثبت السياق أثناء التنقل بين التبويبات. | products + updated_at + حالة الأقسام المحملة؛ الحقول المعروضة محددة في §7. | اسم/رمز/حالة/صورة أساسية/عدد متغيرات؛ updated_at للتزامن فقط؛ لا تكلفة. | حفظ تعريف شامل؛ نشر/أرشفة/استعادة فوري في T9. | Loading / Dirty / Saving / Saved / Conflict / Error؛ تعارض الرأس يوقف الحفظ؛ صفر صفوف = تعارض. | AppPageHeader وAppBadge وAppTabs من Core بعد فحص الكود؛ شريط الحفظ/dirty خاصان بالتجميع في الخطوة 3. | الهاتف يعرض ملخصاً مضغوطاً؛ التابلت/المكتب رأس ثابت؛ LTR للرموز وRTL حسب locale. | Widget matrix 360/600/900/1200 × RTL/LTR × Light/Dark؛ conflict/dirty tests. | 3 |
| W1 | الخطوة الأولى من S07: إدخال البيانات الأساسية قبل ربط التصنيفات. | products + lookups مشتركة للنوع والماركة والبلد. | name إلزامي؛ product_type_id إلزامي؛ slug مولد قابل للتعديل في متقدم؛ model_code اختياري، ويمكن اقتراحه من الخادم بصيغة PREFIX-00001 دون حجز؛ التخصيص النهائي ذري عند الإنشاء/الحفظ. prefix من brand.slug المطبع أو GEN عند غياب الماركة؛ القيم الفارغة تُحفظ NULL. | التالي إلى W2؛ لا إنشاء قبل إكمال الخطوتين. | Initial/Loading/Validation Error/Lookup Error؛ NOT NULL و23505 للـ slug يترجمان على الحقل. | AppStepper من Core؛ AppTextField/Dropdown من Core؛ عقد lookups من الخطوة 2. | عمود واحد على الهاتف، عمودان عند اتساع الحاوية؛ رموز slug/model_code LTR. | Unit validators وlookup Repository وWidget overflow/RTL. | 3 |
| W2 | الخطوة الثانية من S07: التصنيفات والأجناس اللازمة لنسخ مقاسات النوع. | product_categories وproduct_genders وcategories/genders lookups. | اختيار تصنيف واحد أو أكثر وفق عقد S07؛ الأجناس اختيارية/متعددة وفق product_genders؛ لا نقل الجنس إلى T6. | حفظ كمسودة ينشئ المنتج؛ بعد النجاح نسخ المقاسات ثم tab=colors. | Loading/Empty/Error/Permission Denied؛ فشل النسخ لا يُخفى؛ ERP29 إذا حاول إنشاء published. | AppStepper وAppChipSelect من Core؛ QuickCreateLauncher أو رابط CAT-07. | منتقي متعدد قابل للتمرير على الهاتف؛ شجرة التصنيفات لا تتجاوز عرض الحاوية؛ RTL. | Cubit/Repository tests لخطوتين، إنشاء draft، فشل النسخ والتنقل. | 3 |
| T1 | البيانات الأساسية لمنتج موجود؛ مرجع الشاشة لتصميم الأقسام والحفظ. | products؛ تفاصيل الأعمدة في §7. | name/type والحقول الاختيارية وفق DATA_MODEL؛ slug لا يظهر إلا في متقدم؛ قفل النوع وفق D-02-09. | كل تعديل تعريف يدخل الحفظ الشامل؛ تغيير النوع قبل القفل يتطلب تأكيداً. | Loading/Content/Dirty/Conflict/Error؛ 23505 slug؛ تعارض updated_at. | Cubit مستقل + ProductDefinitionSection؛ Core form widgets. | تخطيط مرن؛ الحقول التقنية LTR؛ لا overflow عند الاسم الطويل. | Unit/Repository/Cubit/Widget؛ اختبار تعارض الرأس و250 حرفاً. | 3 |
| T2 | إدارة ألوان المنتج البسيطة وربطها بالمنتج؛ S46/S08. | product_colors وcolors؛ مكونات المركب product_color_components. | اسم اللون مطلوب؛ code/hex من المرجع؛ المركب: مجموع نسب الألوان داخل كل جزء 100% وفق ملاحظة DATA_MODEL؛ التحقق الحي للـ trigger V3 مطلوب. | تعديلات الألوان ضمن الحفظ الشامل؛ QuickCreate للون مرجعي مستقل. | Empty: لا ألوان مضافة؛ Loading/Error/Dirty؛ 23514/ERP22 بسياق اللون [يُتحقق]. | Cubit/Repository خاصان بالميزة؛ AppColorSwatch/AppColorPicker من Core؛ توسعة المركب في الخطوة 1. | قائمة/شرائح قابلة للالتفاف على الهاتف؛ عينة اللون لا تعتمد على اللون وحده؛ RTL. | Unit لنسب الألوان، Repository matrix، Widget RTL/Theme. | 4 و4ب |
| T3 | مجموعات المقاسات ومقاسات المنتج ونسخ مقاسات النوع وفق الجنس. | product_size_groups وproduct_sizes وproduct_type_size_groups وsizes. | مجموعة افتراضية وحيدة تعتمد؛ إن تعددت يختار المستخدم؛ لا إخفاء مقاس له متغير؛ بلا مقاسات مسموح. | المجموعات والمقاسات ضمن الحفظ الشامل؛ إخفاء مقاس = حذف صف product_sizes فقط عند عدم وجود متغير مرتبط (FK 23503 يحمي المستخدم)؛ النسخ بعد إنشاء المسودة. | Empty: لا مقاسات مضافة؛ Loading/Error/Dirty؛ FK 23503 عند حذف مستخدم. | Cubit/Repository خاصان بالمقاسات؛ AppChipSelect/Core controls. | قوائم متداخلة أو اختيار مريح حسب المساحة؛ لا شبكة تحرير. | اختبارات اختيار default والجنس والنسخ والحذف المحمي. | 4 |
| T4 | قائمة متغيرات المنتج وفلاترها ومعاينة التوليد؛ S08. | product_variants + product_colors/product_sizes؛ لا variant_costs. | SKU ASCII كبير قابل للتعديل؛ فحص تكرار مسبق؛ وحدة واحدة للحوار إذا كان نوع المنتج يتطلبها، وإلا تبقى اختيارية؛ الأبعاد الفارغة مسموحة؛ سقف التوليد يحدد بالقياس. | التوليد/التعديل/التفعيل/الإيقاف فوري؛ يشترط حفظ T2/T3 أولاً. | Empty: لا متغيرات؛ Loading/Error/Conflict/Duplicate؛ 23505 SKU و23503 FK؛ V2/V13/V16. | Generator Domain؛ Cubit مستقل؛ AppDataTable/FilterBar من Core؛ حوار N2. | جدول على المكتب وبطاقات/قائمة على الهاتف؛ SKU LTR؛ فلاتر قابلة للطي. | Unit للتركيبات والحد، Repository duplicate preflight، Widget overflow. | 5 |
| T5 | إدارة باركودات المتغير: إدخال يدوي، توليد داخلي، مسح اختياري، ثم طباعة الملصقات كآخر تسليم وظيفي في CAT-02. | barcodes وproduct_variants. | `source=factory/internal` مستقل عن `barcode_type`؛ EAN13/EAN8/UPC/UPCE/CODE128/CODE39/ITF14؛ باركود المصنع يمكن أن يتعدد، والداخلي الفعال واحد لكل متغير؛ قيمة الباركود فريدة عالمياً؛ التوليد الداخلي عبر `assign_internal_barcode`. | الإدخال اليدوي متاح دائماً للمصنع والداخلي؛ المسح HID أولاً كوسيلة إدخال إضافية؛ الطباعة عبر قالب متصفح بسيط في V1، بمحتوى متوسط (الباركود + SKU + اسم المنتج + اللون + المقاس)، وتنفذ في آخر مرحلة CAT-02. الطباعة ليست شرطاً لحفظ المنتج أو نشره. | Empty: لا باركودات؛ Loading/Error/Duplicate/Invalid/Permission Denied؛ 23505 و23514 بسياق؛ V5. | Barcode validator وCubit؛ AppTextField؛ HID adapter؛ browser print template. | حقل LTR ومركّز؛ الإدخال اليدوي أساسي؛ لا ادعاء بدعم جهاز غير مختبر. | Unit لكل صيغة وحدود checksum؛ Widget إدخال يدوي/Enter؛ REST/JWT؛ اختبار طباعة المتصفح والقالب. | 5 ثم آخر تسليم في 10 |
| T6 | ربط الجداول الوصفية الثمانية؛ الجنس في W2 وليس هنا. | sports/age_groups/seasons/collections/tags/materials/fabrics/care_instructions. | اختيار متعدد/مفرد وفق كل جدول وسيناريوه؛ نسب الخامات تتحقق وفق Trigger [يُتحقق]. | كل التغييرات ضمن الحفظ الشامل. | لكل جدول Empty مستقل؛ Loading/Error/Dirty؛ فشل جدول لا يمحو اختيارات غيره. | Typed entities/use cases لكل جدول؛ AppChipSelect من Core؛ لا محرك Map عام. | مجموعات اختيار تتدفق على الهاتف؛ RTL/LTR للنصوص حسب locale. | Repository/Cubit tests لكل علاقة، نسب الخامات، Widget empty states. | 6 |
| T7 | إدخال قيم خصائص المنتج وخياراته بحسب تعريفات نوع المنتج؛ S53. | attributes/product_type_attributes/product_attribute_values/product_option_values. | النوع والقيمة وفق data_type؛ required حسب التعريف؛ لا variant_option_values في v1. | القيم ضمن الحفظ الشامل؛ تغيير النوع يتطلب تأكيداً بعدد القيم التي لن تبقى ضمن النوع الهدف؛ القفل للمتغيرات ومجموعات الخيارات. | Empty: لا خصائص معرفة؛ Loading/Error/Validation؛ ERP27/ERP28 [مفاتيحها تُراجع]. | DynamicFormRenderer داخل الميزة؛ typed field widgets حسب نوع الخاصية. | تخطيط الحقل حسب نوعه وعرض الحاوية؛ دعم النص الطويل وRTL. | Unit لكل data_type/required، Repository، Widget empty/validation. | 7 |
| T8 | رفع وعرض صور المنتج وصور الألوان؛ S55. | product_images/color_images وStorage bucket product-images. | JPEG/PNG/WebP والحجم والمسار وفق B-39 وV6؛ alt_text/image_type/is_primary/sort_order. | رفع/حذف/ترتيب/تعيين أساسية فوري وخارج المنسق. | Empty: لا صور؛ Uploading/Uploaded/Attach Error/Delete Error/Permission Denied؛ ERP22 و403 [يُتحقق]. | StorageImageUploader/ImagePolicy/ImagePickerPort من Core بعد فحص التوقيع؛ RPC حسب الهدف. | شبكة صور تتكيف مع الحاوية؛ ترتيب الأسهم يبقى مفهوماً في RTL. | اختبار بايتات/مسار/نوع/حجم/فشل attach/delete و12 صورة. | 9 |
| T9 | إظهار جاهزية المنتج وإدارة دورة النشر/الأرشفة/الاستعادة؛ S54. | products.status وproduct_missing_required وvariant_prices count. | الحالات draft/published/archived؛ قائمة الجاهزية تنبيهية لا تمنع؛ لا حقول تكلفة. | النشر/الأرشفة/الاستعادة فوري؛ لا إلغاء نشر. | Empty readiness تعني لا نواقص؛ ERP28/ERP29 وERP02 مترجمة؛ Loading/Error. | Cubit/UseCase lifecycle؛ AppBadge/InlineBanner من Core. | الرأس والجاهزية لا يحجبان المحتوى؛ رسائل قصيرة على الهاتف. | اختبارات انتقالات الحالة وERP28/29 وWidget readiness. | 8 |
| N1 | نافذة إنشاء/تعديل لون بسيط أو مركب من T2. | colors/product_colors/product_color_components. | اسم مطلوب؛ اقتراح قابل للتعديل؛ أجزاء ونسب ومجموع 100% [V3]. | تعريف اللون ضمن الحفظ الشامل؛ quick-create المرجعي مستقل. | Validation/Dirty/Error؛ 23514 أو ERP22 [يُتحقق]. | AppFormDialog وAppColorPicker من Core؛ محرر المركب جديد في 4ب. | Dialog يتحول إلى مساحة مناسبة للهاتف؛ RTL. | Widget layout matrix وUnit نسب وRepository atomic payload. | 4 و4ب |
| N2 | حوار توليد المتغيرات من T4. | الألوان/المقاسات المحفوظة وproduct_variants وStorageService. | وحدة واحدة؛ معاينة SKU؛ duplicate preflight؛ أبعاد فارغة؛ سقف [يُتحقق]. | توليد فوري؛ تعطيل إذا T2/T3 dirty. | Loading/Preview/Duplicate/Limit/Failure؛ 23505/23503. | Domain Generator؛ AppFormDialog وSearchableDropdown من Core. | قائمة معاينة قابلة للتمرير؛ أزرار واضحة بالهاتف. | Unit generator، duplicate tests، Widget no-overflow. | 5 |
| N3 | حوار إضافة/تعديل باركود المصنع أو الداخلي مع وضع المسح السريع. | barcodes وvariant_id. | source=factory/internal منفصل عن barcode_type؛ EAN13/EAN8/UPC/UPCE/CODE128/CODE39/ITF14؛ barcode فريد عالمياً؛ زر توليد الداخلي يستدعي assign_internal_barcode؛ المسح يبحث دون فلترة source. | فوري؛ Enter يحفظ وينقل التركيز للمتغير التالي. | Invalid/Duplicate/Saved/Error؛ 23505/23514. | Validator وCubit؛ AppFormDialog/TextField من Core. | حقل LTR؛ تركيز لوحة المفاتيح لا يخرج من السياق. | Unit validation وWidget Enter/focus. | 5 |
| N4 | حوار اختيار/رفع صورة لمنتج أو لون. | Storage ثم attach_product_image أو attach_color_image. | ملف بايتات، نوع/حجم، target typed، مسار معتمد؛ لا مسار محلي في DB. | فوري؛ الملف يرفع ثم يربط. | Picking/Uploading/Attaching/Success/Failure؛ ERP22/403. | StorageImageUploader وImagePolicy وImagePickerPort من Core. | على الهاتف منتقي ملفات مناسب؛ معاينة responsive. | Unit policy وRepository attach failure وWidget progress. | 9 |
| N5 | تأكيدات تغيير النوع والأرشفة/الاستعادة والخروج والتعارض. | حالة المنتج وupdated_at وdirty registry. | سبب القفل يظهر؛ لا تأكيد عند تبديل تبويب؛ تأكيد الخروج عند dirty. | فوري بحسب الفعل؛ discard لا يرسل حفظاً. | Confirm/Cancel/Conflict/Dirty؛ تعارض updated_at. | showConfirmDialog وUnsavedChangesGuard من Core. | حوار/ورقة سفلية حسب المساحة وRTL. | Widget confirm/cancel/guard/conflict. | 3/8 |
| N6 | إضافة سريعة لماركة/تصنيف/لون من نموذج المنتج. | Brands/Categories/Colors lookups ومحررات CAT-07. | التحقق يتبع محرر الكيان المرجعي؛ لا تكرر حقوله هنا. | إنشاء الكيان المرجعي مستقل وفوري؛ أو تنقل إلى CAT-07 إذا منع ADR-0004 inline. | Loading/Success/Validation/Permission Denied؛ أخطاء المحرر الأصلي. | QuickCreateLauncher عقد Core مستقل عن Presentation/Data؛ لا استيراد بين Features. عند تعذر العقد، التنقل إلى CAT-07 عبر ملف routes فقط وفق ADR-0004. | Dialog على المساحات الواسعة وصفحة CAT-07 على الهاتف/عند الحاجة. | اختبار عقد الإطلاق والرجوع وتحديث lookup. | 2 |

### 1.1 قواعد عامة لا تتكرر في الجداول

**حدود الإضافة السريعة (ADR-0004):** يمنع استيراد محررات أو صفحات أو Cubits أو Data من CAT-07 إلى CAT-02. يُبنى QuickCreateLauncher كعقد Core أو Domain عام مستقل عن Presentation/Data، ويُربط بالتسجيل العام دون اعتماد Feature على Feature. ووفق طلب المالك في الخطوة 0، لا يُحصر التصميم في CAT-02 أو brands/categories/colors: يجب أولاً جرد كل كيانات الكتالوج والميزات التي تحتاج إنشاء/إضافة، ثم تحديد نمط الإضافة الأنسب لكل كيان (inline سريع، محرر متخصص، أو Route) وتصنيف الحقول إلى مباشر/متخصص/مشتق/غير قابل للإنشاء السريع. لا يُعمم المكوّن على المشروع قبل إتمام هذا التدقيق واعتماد عقد موحد وخطة ترحيل. إن لم يتحقق العقد في موضع معين، فالبديل هو فتح شاشة الإنشاء عبر Route مع حفظ حالة الشاشة والعودة وتحديث lookup. راجع `docs/architecture/ADR/0004-feature-imports-through-routes-only.md`.

- القراءة لأي مستخدم authenticated وفق RLS؛ الكتابة catalog.manage فقط. لا catalog.view في v1.
- حالات كل واجهة: Loading/Content/Empty/No Results/Error/Permission Denied/Processing/Dirty/Conflict بحسب انطباقها. لا بيانات وهمية ولا تحويل unknown إلى صفر.
- Responsive حسب مساحة الحاوية وTokens عبر context.ui؛ اختبار 360/600/900/1200 × RTL/LTR × Light/Dark. لا أرقام بصرية حرفية.
- slug وSKU والباركود وmodel_code تعرض LTR؛ اتجاه الصفحة من نظام الترجمة.
- Light/Dark من context.ui.theme.colors وsemanticColors؛ لا Colors خام ولا ألوان محلية موازية. النصوص عبر AppKey وkey_registry عربي/إنجليزي.
- لا تجلب CAT-02 أي حقل من variant_costs أو بيانات التكلفة؛ الجاهزية تستعلم عن variant_prices فقط.

## الجزء ب — القرارات

### 2. سجل القرارات النهائي

المعرّفات D-02-01..29 مرجع ثابت. «المالك» قرارات صريحة؛ «مقبول من المالك» مقترحات وافق عليها؛ «مستنتج» استنتاج من الوثائق/المخطط لا تحقق حي.

| المعرّف | المصدر | القرار | الأثر في التنفيذ |
|---|---|---|---|
| D-02-01 | المالك | slug تلقائي ومخفي وقابل للتعديل في «متقدم»: <brand.slug أو p>-<model_code بعد ASCII أو فارغ>-<6 رموز base36 عشوائية> وفق Slug.pattern؛ عند 23505 إعادة توليد اللاحقة حتى 3 محاولات ثم خطأ واضح. | مولّد slug واختبارات uniqueness؛ لا CHECK مفترض في القاعدة. |
| D-02-02 | المالك (محدّث بقرار R6-SKU واختيار 2026-12-02) | SKU يقترح بصيغة model_code-color-size؛ عند غياب جزء يستخدم معرفاً ثابتاً لذلك الجزء مع الأجزاء المتاحة، ويظل قابلاً للتعديل. لا يخلط مع الباركود. | مولّد SKU ومعاينة وتعديل واختبار uniqueness؛ لا سؤال مالك إضافي. |
| D-02-03 | المالك | إنشاء بمعالج خطوتين: W1 البيانات الأساسية، W2 الجنس والتصنيفات؛ عند إتمام المعالج تحفظ المسودة وتورّث مجموعات/مقاسات النوع المناسبة وفق الجنس والتصنيفات والاختيارات. | AppStepper موجود/مطلوب وفق CORE_MAP؛ واجهة CAT-02 غير منفذة. |
| D-02-04 | المالك | القراءة لأي authenticated وفق RLS، والكتابة catalog.manage فقط. لا catalog.view في v1؛ يسجل X-10 ويغلق B-33. تبسيط حارس CAT-01 أيضاً. | مراجعة حارسي CAT-01/CAT-02؛ RLS حد الأمان. |
| D-02-05 | المالك (مواءمة مع L5) | حالات المنتج draft/published/archived وفق شروط النشر؛ لا حذف فعلي. إجراءات دورة الحياة بعد الإنشاء هي الأرشفة والاستعادة فقط؛ لا إجراء حذف أو تعطيل بديل. | حصر الأفعال والتحقق من توافق الحراس وشروط ERP28/ERP29. |
| D-02-06 | المالك (محدّث بقرار L2) | بعد المعالج: الأساسي، الألوان، المقاسات، المتغيرات، الباركود/الصور/الإضافي، المراجعة. مخطط الخطوات الثماني مؤشر تقدم مستقل وليس تبويبات. | تحديث AppTabs وV1_SCOPE والروابط. |
| D-02-07 | المالك | الجنس والتصنيفات في W2؛ تقترح روابط النوع/الجنس مجموعة مركزية، ويسمح اختيار مجموعة أخرى ومقاسات جزئية أو من خارج الاقتراح. تنسخ الاختيارات عند الحفظ ولا يفترض trigger للوراثة. | طبقة وراثة/اختيار CAT-02 مع إحالة CAT-07_size_systems. |
| D-02-08 | المالك | وحدة المتغير تختار مرة واحدة في حوار التوليد وتطبق على الجميع؛ تذكر آخر اختيار محلياً للجهاز/المستخدم عبر StorageService. | تفضيل غير حساس واختبارات الاستعادة. |
| D-02-09 | المالك | قفل product_type_id عند وجود متغيرات أو قيم product_attribute_values/product_option_values؛ قبله يسمح بالتغيير مع تأكيد وشرح. | حارس Domain وواجهة واختبارات. |
| D-02-10 | المالك (محدّث بقرار L3) | زر حفظ عام واحد لكامل صفحة CAT-02 عبر RPC ذرية B-57؛ B-42 يبقى متوافقاً للأقسام الأصلية. | لا حفظ جزئي؛ B-57 مطبق ومختبر SQL، وREST/JWT ما زال مطلوباً. |
| D-02-11 | المالك | طبقة البيانات وDomain للألوان جاهزة للمركّب من البداية؛ واجهة البسيط في 4 والمركّب في 4ب ضمن v1. | نمذجة المكونات والنسب أولاً. |
| D-02-12 | المالك (محدّث بقرار R9) | مصفوفة لون × مقاس في 5b مع تحديد كل خانة/صف/عمود؛ ينشأ المحدد فقط ولا يفرض حاصل الضرب الكامل. | UI غير منفذ؛ يبدأ بعد اعتماد المعاينة والألوان. |
| D-02-13 | المالك (موسع بطلب Step 0 بتاريخ 2026-12-02) | عقد QuickCreate عام لا يقتصر على brands/categories/colors؛ يحدد النمط الأنسب لكل حقل/كيان في الكتالوج والميزات المستهلكة بعد جرد المشروع. | دراسة Step 0 ثم عقد موحد وخطة ترحيل؛ لا استيراد Feature مباشر وفق ADR-0004. |
| D-02-14 | المالك (محدّث بقرار R11/L2) | صور المنتج وصور الألوان ضمن تبويب الباركود/الصور/الإضافي وخطوة الصور في مخطط الإنجاز؛ تُدار صور المنتج وصور الألوان معاً. | واجهة غير منفذة؛ مراجع Storage/attach موثقة في Backend. |
| D-02-15 | مقبول من المالك | تزامن تفاؤلي على رأس المنتج بـ updated_at؛ صفر صفوف متأثرة = تعارض. | إيقاف الحفظ عند تعارض الرأس. |
| D-02-16 | مقبول من المالك | عداد اكتمال/نواقص لكل تبويب ورأس ثابت (صورة، اسم، رمز موديل، حالة، عدد المتغيرات، شريط الحفظ). | مصدر حالة موحد للرأس والعدادات. |
| D-02-17 | مقبول من المالك | جاهزية النشر تنبيهية: بلا متغيرات فعالة/صورة أساسية/تصنيف أساسي/باركود/سعر عبر variant_prices؛ لا تُجلب أي تكلفة. | تنبيه لا يمنع؛ لا استعلام تكلفة. |
| D-02-18 | مقبول من المالك | اقتراح قابل للتعديل لاسم اللون المركب واسم المتغير وslug وSKU. | اقتراحات لا تستبدل اختيار المستخدم. |
| D-02-19 | محسوم بقرار R8 | المسح طريقة إدخال إلى جانب الكتابة اليدوية؛ البحث بالقيمة يفتح المتغير المرتبط، دون تمييز مصدر factory/internal. الإدخال اليدوي متاح دائماً وهو المسار الأساسي؛ HID أول وسيلة مسح اختيارية في V1؛ الكاميرا خارج النطاق الحالي. لا يبقى سؤال مالك مفتوح في D-02-19. | Core/Platform adapter واختبارات؛ المسح ضمن V1. |
| D-02-20 | مقبول من المالك | اسم التبويب «التصنيف الوصفي» وحقل المنتج «وصف المنتج». | توحيد النصوص والترجمة. |
| D-02-21 | مقبول من المالك | ترتيب الصور بأسهم أعلى/أسفل؛ السحب والإفلات X-06. | لا drag/drop في v1. |
| D-02-22 | مستنتج | منتج بلا ألوان و/أو بلا مقاسات مسموح؛ size_id وproduct_color_id يقبلان NULL وفق DATA_MODEL؛ الأبعاد الفارغة مدعومة. | التحقق الحي قبل التنفيذ. |
| D-02-23 | المالك (محدّث بقرار L5) | لا حذف فعلي للمنتج؛ إجراءات دورة الحياة المتاحة بعد الإنشاء هي الأرشفة والاستعادة فقط. النشر يظل ضمن مراجعة المنتج وشروط ERP28/ERP29. | حصر الإجراءات والتحقق من توافق حراس القاعدة قبل التنفيذ. |
| D-02-24 | المالك (محدّث بقراري R6/R8) | باركود المصنع factory والداخلي internal فقط؛ كلاهما ظاهر وقابل للتعديل؛ لا package association. المسح والطباعة ضمن V1؛ GS1 دراسة فقط ولا GTIN إلزامي للداخلي. | عرض/تعديل/مسح/طباعة؛ لا ادعاء دعم طابعة قبل الاختبار. |
| D-02-25 | مستنتج | سقف التوليد يقاس بالأداء؛ 200 قيمة مقترحة فقط وسمها [يُتحقق]. | لا تثبيت حد قبل benchmark. |
| D-02-26 | مستنتج | Cubit مستقل لكل تبويب مع تحميل كسول؛ الأقسام المحملة فقط تسجل في منسق الحفظ. | لا Cubit ضخم ولا إرسال لتبويب لم يفتح. |
| D-02-27 | مستنتج | DynamicFormRenderer داخل CAT-02 في الخطوة 7؛ يرفع إلى Core عند مستهلك ثانٍ. | لا تعميم مبكر. |
| D-02-28 | مستنتج | لا EditableGrid ولا AmountField ولا أسعار/تكاليف في CAT-02. | منع مكونات/بيانات خارج النطاق. |
| D-02-29 | مستنتج (محدّث 2026-12-02 بعد B-57) | إنشاء المسودة ودورة الحياة فقط خارج الحفظ العام؛ المتغيرات والباركود وmetadata الصور ضمن الحفظ الذري العام. رفع bytes إلى Storage خارج المعاملة مع cleanup موثق. | وسم كل إجراء في مرجع الواجهات وتطبيق B-57. |

### 2.1 القرارات المؤجلة

لكل بند سبب تأجيل وموعد إعادة سؤال وتصميم يمنع إعادة البناء:

| المعرّف | المؤجّل | سبب التأجيل | يُعاد السؤال عند | لماذا لا يستلزم إعادة بناء |
|---|---|---|---|---|
| X-01 | مصفوفة لون × مقاس | كان مؤجلاً؛ أُغلق بقرار R9 بتاريخ 2026-12-02 وأصبحت المصفوفة 5b معتمدة. | — | حلّ محله R9؛ يبقى التاريخ هنا للتتبع. |
| X-02 | نسخ منتج/الوصف من مشابه (S51) | تحسين إدخال غير لازم لإطلاق الأساس. | بعد الخطوة 8 | يملأ Draft عبر المنسق نفسه. |
| X-03 | عمليات جماعية على المتغيرات | تحتاج تبرير حجم الاستخدام. | بعد الخطوة 5 | إجراءات المتغيرات مستقلة عن تعريف المنتج. |
| X-04 | سجل تعديلات من audit_logs (audit.view) | يعتمد على ACC-05 والصلاحية. | مع ACC-05 | تبويب lazy مستقل. |
| X-05 | variant_option_values كبعد ثالث | مؤجل لكن يجب ألا يكسر التوليد. | الخطوة 5 قبل الكود | يتحقق المولد من وجود قيم غير مدعومة ويوقف بأمان. |
| X-06 | سحب وإفلات الصور | الأسهم كافية في v1. | بعد الخطوة 9 | sort_order مستقل عن وسيلة التفاعل. |
| X-07 | توليد/طباعة ملصقات الباركود | كان مؤجلاً وفق قرار-73؛ أُغلق بقرار R8 بتاريخ 2026-12-02 وأصبحت الطباعة والمسح ضمن V1. | — | حلّ محله R8؛ يبقى التاريخ للتتبع. |
| X-08 | حذف مسودة بلا متغيرات | لا حذف منتج في v1. | بعد الخطوة 8 | الأرشفة الحالية لا تعتمد على الحذف. |
| X-09 | إلغاء النشر إلى مسودة | يتطلب التحقق من product_publish_guard. | عند طلب العمل | انتقالات الحالة معزولة في خدمة. |
| X-10 | catalog.view | D-02-04 يحسم القراءة المفتوحة في v1. | عند الحاجة لحجب القراءة عن دور | read/write منفصلان؛ إضافة صلاحية لاحقاً لا تعيد بناء الشاشة. |
| X-11 | CHECK slug وفهرس pg_trgm (B-40/B-41) | تحسينان اختياريان بعد تدقيق البيانات والأداء. | قبل الإطلاق/عند قياس البحث | إضافة constraint/index لا تغير واجهة النموذج. |

### 2.2 اقتراحات أخرى غير محسومة
لا توجد اقتراحات إضافية مفتوحة في هذه الجولة. أي اقتراح لاحق يسجل في OPEN_DECISIONS أولاً ولا يصبح نطاقاً قبل اعتماد المالك.

## الجزء ج — خريطة التنفيذ

### 3. خريطة الخطوات

كل خطوة تحدد الهدف والتبعيات والمكونات/العقود التي تبنى مرة واحدة والملفات والاختبارات ومعيار الإنجاز وبوابة التحقق وما لا يعاد لمسه. المسارات أدناه نمطية وتراجع مقابل بنية المشروع قبل الإنشاء.

| الخطوة | الهدف | يعتمد على | يُبنى مرة واحدة | الملفات المتوقعة | الاختبارات | معيار الإنجاز | بوابة التحقق الحي | ما لا يُلمس لاحقاً |
|---|---|---|---|---|---|---|---|---|
| 0 | تثبيت المواصفة + طلب QuickCreate العام للمشروع | مصادر الوثائق وقرارات المالك وجرد ميزات الكتالوج والمكونات الحالية | توحيد القرارات، تدقيق التعارضات، ودراسة أفضل عقد/تجربة إضافة سريعة قابلة لإعادة الاستخدام عبر كل كيانات الكتالوج والميزات التي تحتاج إنشاء مرجع | CAT-02 وA4 وOPEN_DECISIONS وBACKEND_REQUESTS وCORE_USAGE وجرد CAT-07 وبقية مواضع الاستهلاك | جرد كل الحقول والكيانات ومسارات الإضافة الحالية؛ مقارنة inline/dialog/route/sheet؛ صلاحيات وحفظ حالة النموذج وتحديث lookup ومنع ازدواج CRUD؛ توثيق ADR والعقد وخطة ترحيل تدريجية | اعتماد تصميم موحد يحدد متى تكون الإضافة مباشرة، أو محرراً متخصصاً، أو Route؛ لا يبدأ تعميم المكوّن قبل اكتمال الدراسة | مراجعة وثائق وكود فقط | لا كود أو قاعدة في الخطوة 0؛ لا تعميم قبل قرار معماري موثق |
| 0.5 | التحقق الحي | Supabase وحسابات الاختبار | V1..V16 | لا ملفات Flutter؛ توثيق نتائج الفحص | API/RLS/trigger tests | نتائج ووقت وحساب وطلب/استجابة | V2/V3/V4 قبل 4؛ V2 قبل 5؛ V7/V8 قبل 8؛ V6 قبل 9؛ البذر قبل 7 | لا تنفيذ فوق سلوك مجهول |
| 1 | Core | 0؛ فحص الكود | AppTabs وAppChipSelect وAppStepper وتوسعة AppColorSwatch وStorageImageUploader | lib/app/core/... وtest/core/... وCORE_MAP | اختبارات المصفوفة/RTL/Responsive/Theme | كل الاختبارات والبوابة المعمارية خضراء | فحص API الموجود | لا نسخ داخل Feature |
| 2 | عقود CAT-02 التأسيسية (من دون قائمة CAT-01) | 1 وADR-0004 | lookups المطلوبة للمحرر، عقد QuickCreate المعتمد، DI/Route المشترك | lib/app/features/catalog/shared/... وCore عند الحاجة؛ اختبارات العقود | lookup/QuickCreate/permission/route contract | عقود CAT-02 جاهزة ومختبرة؛ لا بناء Products List Repository/Cubit هنا | RLS وlookup | لا استيراد Feature مباشر؛ قائمة CAT-01 مؤجلة لما بعد الخطوة 3 |
| 3 | CAT-02 وW1/W2/T1 | 2 | H/AppTabs/Stepper/lazy tabs/ProductDraftRegistry/ProductDefinitionSaver/dirty registry وطبقة نسخ المقاسات | lib/app/features/catalog/products/details/... وtest/features/catalog/products/details/... | Unit/Repository/Cubit/Widget/guard | CAT-02 draft؛ حفظ واحد؛ updated_at conflict؛ lazy sections | V10/V11/V12 وRLS/lookup | لا CAT-01 list data layer في هذه الخطوة |
| 3ب (بعد 3) | CAT-01 Products List | اكتمال الخطوة 3 وعقود CAT-02 | Products List Repository/Cubit/Widgets/Route مع إعادة استخدام عقود Core/lookup وQuickCreate | lib/app/features/catalog/products/list/... وtest/features/catalog/products/list/... | CAT01-AC1..11؛ search/filter/sort/page/return-state وpermission | قائمة منتجات تعمل دون إعادة بناء عقود CAT-02 | RLS وlookup وREST/JWT | لا استيراد Feature مباشر؛ حافظ على query state عند العودة من CAT-02 |
| 4 | ألوان بسيطة ومقاسات | 3 | طبقة ألوان جاهزة للمركب وواجهة بسيطة ومجموعات/مقاسات | lib/app/features/catalog/products/details/{colors,sizes}/... وtest/features/catalog/products/details/{colors,sizes}/... | النسب/الوراثة/إخفاء مستخدم | S46/S48 وV2/V3/V4 | V2/V3/V4 | لا طبقة ألوان بسيطة مغلقة |
| 4ب | اللون المركب | 4 | محرر الأجزاء والنسب | lib/app/features/catalog/products/details/colors/... وtest/features/catalog/products/details/colors/... | 0/100 ومجموع النسب والإضافة/التعديل/الحذف | V3 | V3 | إرسال جماعي لا صفوف وسيطة |
| 5 | المتغيرات والباركود | 4 | Generator وSKU والفلاتر والوحدة وValidator | lib/app/features/catalog/products/details/{variants,barcodes}/... وtest/features/catalog/products/details/{variants,barcodes}/... | تركيبات فارغة وكبيرة وتكرار | V2/V5/V13/V16 | V2/V5/V13/V16؛ قياس السقف | المصفوفة ليست شرطاً للمولد |
| 5ب | تنفيذ مصفوفة اللون × المقاس | 5 + اعتماد المعاينة والألوان | عرض مشتق من الألوان والمقاسات المحفوظة، تحديد انتقائي للصف/العمود/الخلية | ملفات الواجهة والاختبار | اتساق العرض مع variants وعدم إنشاء غير المحدد | R9 يحسم قرار المنتج؛ يبدأ التنفيذ بعد اعتماد المعاينة والألوان | اختبارات المصفوفة والـvariants | لا جدول بيانات ثانٍ؛ X-01 تاريخي مغلق بـR9 |
| 6 | التصنيف الوصفي | 3 | ثمانية جداول typed؛ الجنس خارجها | lib/app/features/catalog/products/details/descriptive/... وtest/features/catalog/products/details/descriptive/... | Repository/Cubit/Widget لكل علاقة | S51-AC1 | تحقق القراءة والبذر | لا تكرار genders |
| 7 | الخصائص | 3 + بذر | تعريفات الخصائص وDynamicFormRenderer محلي | lib/app/features/catalog/products/details/attributes/... وtest/features/catalog/products/details/attributes/... | أنواع وrequired وRepository/Cubit/Widget | S53 وERP27/28 | بذر attributes وربط نوع اختباري | لا رفع renderer قبل مستهلك ثانٍ |
| 8 | النشر | 7 | انتقالات الحالة وقائمة النواقص | lib/app/features/catalog/products/details/publish/... وtest/features/catalog/products/details/publish/... | ERP28/29 والانتقالات | S54-AC1/2 | V7/V8 | لا تكرار قواعد الجاهزية |
| 9 | الصور | 3 | محرك رفع واحد وRPC حسب الهدف | lib/app/features/catalog/products/details/images/... وtest/features/catalog/products/details/images/... | المسار والنوع والحجم والفشل والحذف | S55-AC1..4 | V6 | الرفع فوري |
| 10 | التحصين وB-57 | كل الخطوات | دمج عقد الحفظ الذري الموسع B-57 في المنسق، اختبارات REST/JWT وResponsive/RTL/Theme | lib/app/features/catalog/products/details/... وtest/features/catalog/products/details/... والوثائق المتأثرة | Full tests/RLS/concurrency/atomicity | RPC ذرية تغطي كل أقسام CAT-02 مستخدمة فعلياً بلا regression | B-57 مكتمل ومختبر SQL ثم REST/JWT؛ B-42 وحده غير كافٍ؛ V1..V16 وCI والتحقق البصري بوابات مستقلة | واجهة المنسق لا تتغير |

### 3.1 قواعد «لا إعادة بناء»

1. الشاشة المرجعية T1 تثبت نمط Cubit/Repository/ترجمة الأخطاء/dirty؛ أي تبويب يخالفها يصحح قبل البناء فوقه.
2. كل التبويبات تتصل بالمنسق من الخطوة 3؛ لا زر حفظ داخل تبويب.
3. طبقة الألوان تستوعب المركب قبل واجهة اللون البسيط.
4. عقد lookups وQuickCreate يسبقان نموذج المنتج؛ لا استيراد Feature مباشر.
5. التحقق الحي بوابة لكل تبويب يعتمد على Trigger/RPC/RLS غير مؤكد.
6. لا مكوّن Feature مشترك يتكرر في Core؛ DynamicFormRenderer استثناء موثق حتى مستهلك ثانٍ.
7. الترجمة وkey_registry والاختبارات مع كل خطوة.
8. مصدر الحفظ يستبدل من تسلسلي إلى RPC دون تغيير واجهة المنسق.
9. لا مصفوفة بيانات ثانية ولا أسعار/تكاليف في CAT-02.

## الجزء د — الحفظ الشامل

### 4.1 المبدأ
زر «حفظ» واحد في H لتعريف المنتج؛ يتعطل بلا تغييرات ويعرض عدد الأقسام المعدلة. تظهر dirty وأخطاء التحقق في التبويبات، ويستخدم UnsavedChangesGuard عند الخروج. لا تأكيد عند تبديل التبويب.

### 4.2 ما يدخل الحفظ الشامل
رأس المنتج T1؛ التصنيفات والأجناس؛ مجموعات المقاسات والمقاسات؛ الألوان ومكوناتها؛ التصنيف الوصفي بما فيه الخامات؛ قيم الخصائص. كل قسم يقدم isDirty وvalidate() وtoChange()، وProductDraftRegistry يجمع الأقسام المحملة فقط؛ ما لم يفتح لا يرسل.

### 4.3 ما يطبق خارج الحفظ العام
إنشاء المسودة عبر `create_product_draft` طلب مستقل قبل فتح صفحة التفاصيل. النشر/الأرشفة/الاستعادة إجراءات دورة حياة منفصلة عن حفظ التعريف، وتخضع لحراس الحالة وERP28/ERP29. لا تحذف المنتج فعلياً.

**لا تحفظ أقسام CAT-02 فورياً:** توليد المتغيرات وتعديلها، الباركود، وmetadata الصور كلها تغييرات محلية dirty تُرسل مع زر الحفظ العام عبر B-57. توليد باركود داخلي يرسل `generate_internal=true` داخل payload ولا يستدعي RPC منفصلة من الواجهة.

**الصور:** رفع bytes إلى Storage يسبق RPC لأنه خارج معاملة PostgreSQL. metadata/path فقط تدخل B-57؛ إذا فشل الحفظ ينظف العميل الملفات الجديدة المرفوعة لهذه المحاولة، وإذا نجح ينفذ cleanup للمسارات المعادة من `storage_cleanup_paths` بعد التأكد من نجاح الاستجابة.

**شرط توليد المتغيرات:** يبقى التوليد محلياً؛ لا يُكتب إلى القاعدة ولا يرسل حتى الحفظ العام. لا تمنع الواجهة المستخدم من تعديل ألوان/مقاسات محلية مع وجود متغيرات dirty؛ يجب أن تضمن الحمولة النهائية اتساق المراجع، ويظل FK/trigger هو الحارس النهائي.

### 4.4 البنية المرحلية
- Domain: `ProductDefinitionSaver` interface و`SaveProductDefinition` use case، باستخدام `save_product_definition_full` (B-57).
- الأقسام المحملة فقط تسجل في ProductDraftRegistry؛ كل قسم يوفر isDirty/validate()/toChange(). زر حفظ واحد يجمع كل الأقسام المحملة dirty.
- **B-42:** يبقى RPC أساسياً متوافقاً للأقسام header/categories/genders/size_groups/sizes/colors/descriptive/attributes/option_values؛ B-57 يستدعيه داخلياً ولا يكسر توقيعه أو المستهلكين الحاليين.
- **الحالة الحالية (2026-12-02):** B-57 وB-60 مطبقان على مشروع الاختبار ومختبران SQL فقط. B-57 يضيف variants/barcodes/product_images/color_images، خرائط temp IDs، generated internal barcode، applied، وstorage_cleanup_paths. REST/JWT غير متحقق.
- **التكامل المطلوب:** Flutter يرسل الأقسام المحملة/dirty فقط إلى `SUPABASE_API_INTEGRATION.md §8.6`، ولا ينفذ table writes أو attach/delete مستقلة. أقسام B-42 تمثل الحالة الكاملة للقسم المرسل؛ variants/barcodes قوائم upsert لا تحذف العناصر الغائبة؛ الصور تحذف بعنصر صريح `delete=true`. لا ترسل `header.status` أو `header.variant_key`.
- **التزامن:** B-57 يستخدم B-42 لقفل رأس المنتج والتحقق من updated_at/ERP30. أي فشل DB يعيد كامل تغييرات DB في استدعاء RPC الواحد. Storage upload/delete خارج المعاملة وله سياسة cleanup منفصلة كما في §4.3.

## الملاحق

### 5. الملحق 1 — التحقق الحي

| الرمز | ما يفحص | الطريقة | المتوقع/أثر الاختلاف | الخطوة | الحالة |
|---|---|---|---|---|---|
| V1 | ذرية POST مصفوفة 3 صفوف أحدها مكرر | POST ثم GET | رفض كامل بلا صفوف جزئية | 4/5 | غير متحقق عبر API؛ مطلوب JWT وبيئة اختبار معزولة |
| V2 | product_variants بلا variant_key وهل يمر trigger | POST بلا الحقل | تثبيت NOT NULL/trigger | 5 | تغطية SQL جزئية ضمن DEV-03؛ اختبار REST/JWT لم يُنفَّذ |
| V3 | trg_check_color_components 60/40 بطلب واحد وصفاً بصف وحذف مكون | اختبارات API لكل نمط | قبول/رفض وذرية موثقان | 4ب | تغطية SQL جزئية ضمن DEV-03؛ اختبار API لم يُنفَّذ |
| V4 | check_materials_total بالطريقة نفسها | إدخال/تعديل/حذف | تثبيت الحالة النهائية | 6 | تغطية SQL جزئية ضمن DEV-03؛ اختبار API لم يُنفَّذ، وmaterials=[] لم تُختبر |
| V5 | ux_barcodes_one_primary عند تبديل الأساسي | إضافة أساسي جديد | لا ازدواج أساسي | 5 | لم تُنفَّذ |
| V6 | validate_image_path وصيغ products/<id>/<uuid>.<ext> وcolors/<id>/<uuid>.<ext> وأخطاء attach/delete | رفع وattach/delete حقيقي | تثبيت المسارات والأخطاء | 9 | لم تُنفَّذ |
| V7 | product_publish_guard: published مباشرة ERP29، ناقص ERP28، archived→draft، published→draft، تغيير النوع | اختبار API | الانتقالات الفعلية | 8 | لم تُنفَّذ |
| V8 | product_attribute_value_guard على منشور | تعديل قيمة | تثبيت المنع/السماح | 7/8 | لم تُنفَّذ |
| V9 | kind في v_product_type_attribute_defs وproduct_missing_required وتعليمات العناية | قراءة View/RPC | تثبيت المخرجات | 7/8 | لم تُنفَّذ |
| V10 | RLS بالحسابات الثلاثة على products/variants/barcodes/images/Storage | JWT MANAGER/AUDITOR/masterdata.manage | قراءة authenticated وكتابة catalog.manage | 2/3/9 | غير متحقق end-to-end؛ الأدوار معرفة ولا توجد حسابات اختبار MANAGER/AUDITOR |
| V11 | قبول slug عربي وفرادة وعدم وجود CHECK مخفي | POST slug عربي وفحص القيود | تثبيت العقد | 3 | لم تُنفَّذ |
| V12 | ERP16/22/27/28/29/30 في ErpErrorKeys | فحص الكود والترجمات | AppKey ar/en لكل رمز، بما فيها PRODUCT_VERSION_CONFLICT | 3/7/8/9 | ERP30 أضيف إلى ErpErrorKeys والترجمتين واختبار الرسالة؛ يلزم تشغيل flutter test للتحقق النهائي |
| V13 | FK مركب يمنع حذف product_sizes/product_colors المستخدمة | حذف صف مستخدم | 23503 بلا حذف جزئي | 4/5 | تغطية SQL ضمن DEV-03؛ اختبار REST/JWT لم يُنفَّذ |
| V14 | cascade لمسودة لها أبناء (معلوماتي) | فحص constraints ببيانات مؤقتة | توثيق فقط لا ميزة حذف | 8 | لم تُنفَّذ |
| V15 | get_my_access لدور قراءة فقط | حساب لا يملك catalog.manage | مطابقة القرار/RLS | 2 | لم تُنفَّذ |
| V16 | إلزامية unit_id حسب نوع المنتج | إدخال متغير لأنواع تتطلب وحدة وأخرى لا تتطلبها | تطبيق الانطباق واختبار REST/JWT | 5 | قرار المالك 2026-12-02: الوحدة حسب نوع المنتج؛ القاعدة الحالية تسمح بـNULL، ويلزم فرض الانطباق في الواجهة وBackend |

### 6. الملحق 2 — فجوات Core

| العنصر | القرار | السبب |
|---|---|---|
| AppTabs | فحص الموجود ثم Core إن لم يوجد | تبويبات route/dirty/counters/scroll/RTL |
| AppChipSelect | Core في 1 بعد فحص الموجود | اختيار متعدد ببحث |
| AppStepper | مطلوب Core في 1 | D-02-03 ومعالجات لاحقة |
| AppColorSwatch | توسعة Core في 1 | دائرة مقسمة للمركب دون كسر البسيط |
| StorageImageUploader | توسعة إن لم يعد المسار | RPC تحتاج path؛ لا uploader موازٍ |
| QuickCreateLauncher | عقد عام وفق ADR-0004 في 2 | محررات brands/categories/colors أو رابط CAT-07 |
| DynamicFormRenderer | داخل CAT-02 في 7 | مستهلك واحد حالياً |
| EditableGrid/AmountField | لا يبنيان | خارج الحاجة والنطاق |

**أدوات Core المرشحة لإعادة الاستخدام بعد فحص الكود:** AppPageBody, AppPageHeader, AppBreadcrumb, AppDataTable, FilterBar, SearchableDropdown, AppImageUploadField, ImagePickerPort, FileDropTarget, StorageImageUploader, ImagePolicy, AppColorSwatch, AppColorPicker, AppBadge, AppFormDialog, InlineBanner, AppSkeleton, AppEmptyState, AppDetailsPanel, AppRowActions, AppIconButton, AppSwitch, AppCountBadge, UnsavedChangesGuard, Slug, PostgrestValue, StorageService. CORE_MAP خريطة فقط؛ التنفيذ الفعلي هو المرجع.

### 7. الملحق 3 — تغطية الحقول مقابل DATA_MODEL

| الجدول | الأعمدة التي يحررها CAT-02 | لا يعرضها/لا يرسلها | ملاحظة |
|---|---|---|---|
| `products` | name, slug, product_type_id, brand_id, origin_country_id, authenticity_status, description, model_code, status | id, created_at, uuid, origin_node_id, updated_at (للتزامن فقط) | لا حذف |
| `product_categories` | product_id, category_id, is_primary | — | |
| `product_colors` | name, sort_order | id | |
| `product_color_components` | color_id, part_name, percentage, is_primary, sort_order | id | triggers النسب |
| `color_images`, `product_images` | image_url (عبر RPC)، image_type, alt_text, is_primary, sort_order | id | الكتابة عبر RPC |
| `product_size_groups`, `product_sizes` | كل الأعمدة | — | |
| `product_variants` | sku, variant_name, unit_id, is_default, is_active, size_id, product_color_id | variant_key (trigger)، created_at | |
| `barcodes` | barcode, barcode_type, source (factory/internal), is_primary, is_active | id؛ source افتراضي factory؛ barcode فريد عالمياً | |
| الجداول الوصفية التسعة | كل الأعمدة | — | |
| `product_attribute_values`, `product_option_values` | قيم الخاصية | `variant_option_values`: خارج v1 | |
| **ما لا تلمسه CAT-02** | `variant_costs`, `variant_prices`, `inventory_balances`, `variant_reorder_levels` | | CAT-03/05/09 وINV |



### 8. الملحق 4 — ما لم يُتحقق منه (تحديث 2026-11-30)

التحقق الحي الجزئي موثق بالتفصيل في [تقرير إغلاق P1 وتسليم P2](../reports/CAT-02_P1_CLOSEOUT_P2_HANDOFF.md).

**تم التحقق من قاعدة Supabase الحية:**
- علاقات FK الأساسية لأنظمة ومجموعات ومقاسات المنتج، وروابط مجموعات النوع/الجنس وروابط المنتج/المقاس.
- القيود الفريدة: size_systems.code وsize_groups.code و(sizes.size_group_id, sizes.code)، والمفاتيح الأساسية لجداول الربط.
- v_color_usage وتعريفه ووجود security_invoker=true.
- أدوار MANAGER/AUDITOR/CASHIER معرفة ونشطة؛ لكن لا توجد حسابات Auth فعلية لهذه الأدوار في المشروع الحي وقت الفحص (حساب واحد SUPER_ADMIN).

**ما بقي غير متحقق:**
- V1: ذرية POST المصفوفي عبر PostgREST وGET إثبات عدم وجود صفوف جزئية.
- V10: مصفوفة RLS الفعلية عبر JWTs حقيقية للأدوار MANAGER/AUDITOR/CASHIER، وطلبات القراءة والكتابة على الجداول المحددة.
- اختبارات HTTP الفعلية لـ POST/PATCH/DELETE؛ فحص المخطط والسياسات وحده لا يثبت سلوك API.
- V2–V9 وV11–V16 من مصفوفة §5 ما زالت غير مثبتة ما لم يُذكر خلاف ذلك في التقرير. لا تُعتبر محاولات SQL السابقة نجاحاً موثقاً لأن مخرجاتها لم تكن قابلة للتدقيق في سجل هذه المراجعة.
- لم يُقرأ في هذه المراجعة نص جميع triggers والدوال الواردة في V2–V9، ولم تُنفذ اختبارات سلوكية لها.
- لا يُدّعى فحص بصري Responsive/RTL/Theme على أجهزة ومتصفحات فعلية.

**حالة Flutter:** GitHub Actions run [46522406731](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/46522406731) نجح بعد الدمج على commit 6f9305060a837c8677e7af56d3131fd5a723259b. تشغيل PR السابق وثّق 1,881 اختبار Flutter ناجحاً وAnalyze ناجحاً. لم تُشغّل أوامر Flutter محلياً.

**قرار التنفيذ:** خطوة Core (1) مكتملة وفق الكود وCI. يسمح بالبدء في خطوة 2 وفق §3، مع إبقاء V1/V10 وفحوصات السلوك الحي مفتوحة وعدم الادعاء بإغلاق التحقق الحي الكامل.

---
**اعتماد المواصفة:** الاسم / التاريخ / الملاحظات / قرار بدء الخطوة 1.


### 9. المراجع العامة وحدود المواصفة
- الصلاحيات والحقول والعلاقات وRLS: docs/backend/DATA_MODEL.md؛ لا تعديل عليه في هذه المهمة.
- API وRPC وStorage: docs/backend/SUPABASE_API_INTEGRATION.md؛ يلزم تحديثه عند تسليم B-42.
- CAT-01: docs/design/specs/CAT-01_products_list.md؛ القراءة متسقة مع D-02-04.
- معمارية الميزة وDI والاختبارات: ARCHITECTURE_RULES.md وSCREEN_BUILD_PLAYBOOK.md.
- هذه مواصفة وخريطة تنفيذ، وليست دليلاً على وجود الكود أو نجاح CI أو تحقق Supabase.

---
**اعتماد المواصفة:** الاسم / التاريخ / الملاحظات / قرار بدء الخطوة 1.


---

## 10. قرار المالك — استمرار تنفيذ CAT-02 على عقود Backend المعتمدة (2026-11-30)

هذا القرار يوضح طريقة العمل ولا يغيّر قرارات D-02-01..29:

1. **استمرار التنفيذ:** يكمل فريق Flutter خطوات CAT-02 بالترتيب في §3، ويبني الواجهات والـDomain والـRepositories والـCubits والاختبارات على العقود الحالية المعتمدة، ولا ينتظر فريق Backend كي يبدأ أو يكمل الشاشات.
2. **افتراض التسليم:** يفترض تنفيذ Flutter أن فريق Backend سينفذ المتطلبات الملزمة في `docs/backend/BACKEND_REQUESTS.md` دون تغيير دلالات العقود أو صلاحياتها. B-42 نُفّذ على مشروع الاختبار واختُبر SQL فقط؛ يبقى التحقق REST/JWT، كما أن كود Flutter لا يستدعي RPC حتى الآن.
3. **لا ادعاء بالتحقق:** هذا الافتراض يسمح باستمرار البناء فقط. لا يثبت أن RPC أو RLS أو Storage أو triggers نجحت حياً، ولا يسمح بوسم اختبارات التكامل `passed` قبل تسليم Backend وإجراء الاختبار.
4. **فصل حالة العمل:** تسجل كل خطوة Flutter على أنها `implemented against agreed backend contract` عند اكتمال كودها واختباراتها المعزولة؛ وتسجل بوابة Supabase على حدة `pending backend delivery/verification` إلى أن تصل أدلة API/JWT.
5. **بوابات الإطلاق:** لا يُعلن CAT-02 جاهزاً للإنتاج قبل إغلاق B-39 وB-42 (بما في ذلك REST/JWT) وB-44 وB-45 وB-46 وB-47 وB-48، وتحقق V10/V11/V12 والاختبارات السلوكية المطلوبة. B-43 مطبَّق على مشروع الاختبار لكن cleanup لم يُنفَّذ؛ يلزم عزل بيانات T43/تنظيفها قبل اختبارات قبول تعتمد على بيانات مرجعية.
6. **مسؤولية Backend:** فريق Backend يراجع هذا الملف ويحوّل كل بند ملزم إلى مهمة قابلة للتتبع، ويحدّث الحالة والأدلة في الملف نفسه؛ لا يُترك الطلب بصيغة «اقتراح» أو «قد نحتاج».
7. **حماية البيانات:** كل اختبارات الكتابة والحسابات التجريبية تُجرى في بيئة اختبار معزولة، ولا تُنشأ حسابات أو بيانات اختبار على الإنتاج.

**القرار:** يمكن متابعة تنفيذ الخطوات التالية الآن على هذا الأساس، مع إبقاء بوابات التكامل والإطلاق منفصلة وصريحة.


## تحديث مطابقة القاعدة وعقود CAT-02 — 2026-12-02

### W2 — إنشاء مسودة: مساران مشروعان

**المسار (أ)، الأفضل لكنه اختياري:** RPC `create_product_draft` الذرية، SECURITY INVOKER، authenticated فقط، catalog.manage. الرأس المقبول: name,slug,product_type_id,brand_id,origin_country_id,authenticity_status,description,model_code، ومعه المفتاح الداخلي generate_model_code=true الذي تستهلكه طبقة RPC ولا تمرره إلى B-42 الأصلي؛ status ممنوع (ERP29) وأي مفتاح زائد ERP22. رمز الموديل اليدوي غير الفارغ يحفظ كما هو؛ '' يتحول إلى NULL؛ التوليد النهائي من العداد الذري في نفس المعاملة مع retry عند تعارض الفهرس. categories مع primary واحد على الأكثر؛ genders IDs. تنسخ groups العامة والجنس المختار (matching gender ثم العام، sort_order ثم id). `p_copy_sizes=false` افتراضياً؛ اجعله true فقط عندما يريد التصميم نسخ كل مقاسات المجموعات النشطة غير الإضافية، لا عندما يختار المستخدم بعض المقاسات. ناتجها product_id/slug/updated_at/categories/genders/size_groups/sizes؛ updated_at أول رمز تزامن لـsave_product_definition. أخطاء ERP16/22/29 و23503/23505. 23505 دون مسودة جزئية؛ مسؤولية Flutter retry مع slug لاحق.

**المسار (ب):** إنشاء المنتج ثم الروابط/المجموعات بطلبات منفصلة. يجب على Flutter تحديد إجراء عند فشل خطوة لاحقة (حذف المسودة وفق صلاحيات وعقد آمن، أو إبقاء مسودة قابلة لاستئناف الإكمال مع عرض حالتها بوضوح)، لا ترك partial draft غامضة.

RPC منفَّذة ومختبرة SQL مع rollback بدور authenticated (نجاح draft ومجموعتان و6 sizes، 23505، ERP29، ERP22، 23503 دون بقايا، ERP16 لمستخدم بلا صلاحية)؛ لم تختبر REST/JWT. الاستخدام اختياري، ولا يُفرض المسار (أ).

### الباركود
لا ربط بالعبوة (إزالة ذلك من R6/R7). factory أو internal printed source، والمسح بأي منهما يفتح variant؛ barcode فريد عالمياً. GS1 دراسة فقط، ولا GTIN إلزامي للباركود الداخلي. نموذج Barcode يحمل source، زر generate internal ينادي assign_internal_barcode؛ scan يبحث في barcode دون source.

### صلاحيات وQuick-create
لا نظام صلاحيات جديد؛ RLS و`erp.require_perm` على catalog.manage للحماية الفعلية، وقراءة للمسجلين. UI يقفل زر quick add في read-only أو غياب الصلاحية، ويعرض خطأ القاعدة ويعتمد رد القاعدة. Quick-create عام يستدعي نفس دوال الإضافة، ويصنف حقول direct مقابل derived/calculated. AppQuickCreateLauncher يسجل الاستثناءات ويعرض Failure عبر FlashMessages/MessageViewWidgets؛ لا يعيد null بصمت. محرر التصنيفات يحمل CategoryTree بنفسه عند عدم تمريرها، ويعرض Loading/Error/Retry، ويمنع اختيار الذات والأحفاد.

### الصور وusage
رفع الملف إلى product-images قبل attach، UUID filename من Flutter والمسار بالضبط products/<id>/<uuid>.<ext> أو colors/<product_color_id>/<uuid>.<ext>، jpg/jpeg/png/webp فقط؛ اختلاف ERP22. usage tags/sports من views؛ فشل القراءة يعرض — لا صفر.


## تحديث CAT-02 — عقود القاعدة والقرارات (2026-12-02)

### W2 — إنشاء المسودة
لدى الواجهة مساران صالحان ولا يفرض هذا المستند أحدهما:
1. **المسار A — RPC ذرية (مفضّل):** `POST /rest/v1/rpc/create_product_draft` تنشئ رأس المنتج وروابط التصنيفات والأجناس ومجموعات المقاسات ضمن معاملة واحدة. عقد الدالة مفصل في `docs/backend/DATA_MODEL.md §17`. الاستخدام اختياري.
2. **المسار B — طلبات منفصلة:** إنشاء المنتج ثم الروابط/المجموعات بطلبات منفصلة. على Flutter تحديد سلوك صريح لفشل خطوة لاحقة: حذف المسودة وفق عقد آمن وصلاحيات صحيحة، أو إبقاء مسودة قابلة للاستئناف مع إظهار حالتها. يمنع ترك مسودة جزئية غامضة.

إذا اختارت الواجهة المسار A:
- تضبط `p_copy_sizes=false` عندما يختار المستخدم بعض المقاسات فقط؛ true ينسخ كل المقاسات النشطة غير الإضافية في مجموعات المقاسات المنسوخة.
- `p_copy_size_groups` افتراضياً true؛ ينسخ المجموعات العامة ومجموعات الأجناس المحددة، مع تفضيل صف الجنس المطابق ثم العام.
- RPC منفذة ومختبرة SQL بدور authenticated مع rollback؛ REST/JWT غير متحقق. لا تسجل بوابة التكامل على أنها متحققة حتى الاختبار الفعلي.

### باركود المصنع والداخلي
- نوعا المصدر: `factory` و`internal`؛ الداخلي باركود مطبوع داخلياً. لا ربط بالعبوة، ويُحذف أي افتراض package association من R6/R7.
- قيمة `barcodes.barcode` فريدة على مستوى النظام. عند المسح، يبحث التطبيق بالقيمة دون تمييز source، ثم يفتح المتغير المرتبط.
- زر «توليد باركود داخلي» يستدعي `assign_internal_barcode(p_variant)`. نموذج Barcode يحمل `source` مستقلاً عن `barcode_type`.
- GS1 دراسة فقط؛ لا يُفرض GTIN على الباركود الداخلي.
- **حسم التعارض (R8، 2026-12-02):** قرار المالك الأحدث ينقل مسح وطباعة ملصقات باركود المتغير إلى V1 ويستبدل قرار-73 السابق صراحةً. لا يُعامل تأجيل V2 كقرار ساري. تفاصيل مقاس الملصق ومحتواه والطابعة/طريقة الاتصال تبقى أسئلة تنفيذية مؤجلة إلى ما قبل تنفيذ الطباعة؛ لا يُدّعى دعم طابعة قبل اختبارها.

### صلاحيات والإضافة السريعة
- لا نظام صلاحيات جديد. الحماية الفعلية RLS و`erp.require_perm(['catalog.manage'])` في عمليات الكتابة؛ القراءة للمستخدم المسجل وفق RLS.
- الواجهة تقفل زر الإضافة السريعة في وضع العرض أو عند غياب الصلاحية، وتعرض خطأ القاعدة كما هو مترجم؛ لا تعتمد على إخفاء الزر وحده.
- Quick-create مكوّن عام يمر عبر دوال الإضافة نفسها. تصنّف الحقول إلى مباشرة (سجل مرجعي قابل للإضافة) ومشتقة/حسابية (لا تنشأ كسجل مرجعي مستقل). الصلاحيات تتحكم في إتاحة زر الإضافة.
- **تنبيه ACL:** الفحص الحي وجد منح DML إضافية على usage views ومنح EXECUTE لـservice_role على RPCs؛ التفاصيل في DATA_MODEL §17. لا تعتبر عبارة «SELECT فقط / authenticated فقط» متحققة حرفياً.

### الصور والـusage
- Flutter يولد UUID لاسم الملف ويرفع إلى bucket `product-images` قبل استدعاء attach.
- المسار إلزامي حرفياً: `products/<product_id>/<uuid>.<ext>` أو `colors/<product_color_id>/<uuid>.<ext>`. الامتدادات jpg/jpeg/png/webp فقط. أي اختلاف يرجع ERP22 مع path details.
- حقول usage للـTags/Sports تقرأ من `v_tag_usage` و`v_sport_usage`; عند فشل الطلب تعرض «—» ولا تستبدله بصفر افتراضي.

### فصل حالات الإثبات
- **منفَّذ:** migration/DDL أو RPC موجودة في القاعدة.
- **مختبَر SQL:** اختبارات قاعدة البيانات المذكورة نفذت على SQL/transaction/rollback وفق سجل الاختبار.
- **متحقَّق API/JWT:** لا يُستخدم هذا الوسم إلا بعد اختبار فعلي عبر REST مع JWT بالأدوار المطلوبة وتسجيل النتائج. حتى تاريخ هذه المطابقة، create_product_draft وusage views ومسارات الصور لم تُثبت API/JWT.

## سجل قرارات المالك R1–R11 — 2026-12-01/02

| القرار | المعتمد | الحالة |
|---|---|---|
| R1 المعاينة | معاينة المنتج منفصلة عن جدول المتغيرات؛ بجانب مساحة العمل على الكمبيوتر وأسفلها على الهاتف؛ تصور قبل الإدخال وبعده وما يتغير بالتعديل. | القرار معتمد؛ محتوى المعاينتين والـwireframe التفصيلي يُستكملان عند خطوة التصميم والتنفيذ. |
| R2 الألوان | توزيع مرئي لا متوسط؛ أكثر من لون للقطعة؛ حالات اللون الموحد، لون مستقل لكل قطعة، ومركب لبعض القطع؛ لا يفترض تماثل القطع؛ المعاينة تعرض اسم التركيبة والنسب فقط. | دراسة قواعد العرض لم تبدأ. |
| R3 الإضافة السريعة | تطوير QuickCreateLauncher الحالي كمكوّن عام: بحث/فلترة/ترتيب، مفرد/متعدد، عرض المختار وإزالته، إضافة دون فقد إدخال الشاشة وتحديث القائمة؛ فصل المباشر عن المشتق/الحسابي. | مواصفة قبول؛ التنفيذ لم يثبت. |
| R4 المقاسات | النوع يقترح مجموعة ولا يمنع البدائل؛ يسمح ببعض المقاسات وبمقاس خارج المجموعة؛ مجموعات مركزية فقط. | قواعد الواجهة تحتاج تصميم. |
| R5 الصلاحيات | لا نظام جديد؛ RLS وcatalog.manage هما الحماية، القراءة للمسجلين حسب سياسات القاعدة؛ قفل الزر UX فقط وإظهار خطأ الخادم. | لا تعديل DB. |
| R6 الباركود وSKU | المصنع والداخلي وSKU ثلاثة مفاهيم؛ SKU هو رمز المتغير الفريد ويقترح model-code/color/size مع معاينة وتعديل. | توثيق DB في DATA_MODEL؛ اقتراح SKU واجهة. |
| R7 GS1 | دراسة فقط؛ لا GTIN للداخلي ولا ربط بالعبوة؛ المصنع قد يتعدد والداخلي الفعال واحد لكل متغير. | دراسة GS1 لم تبدأ. |
| R8 الطباعة والمسح | الطباعة والمسح ضمن V1؛ المسح طريقة إدخال إلى جانب الكتابة. | النطاق محسوم ويستبدل قرار-73؛ تنفيذ الواجهة والطباعة/المسح واختبار الأجهزة لم يثبت بعد. |
| R9 المتغيرات | جدول اختيار بعلامات صح مع استبعاد صف/عمود/خانة؛ توليد المحدد فقط؛ جدول كمبيوتر وبطاقات هاتف؛ منتج بلا متغيرات متعددة مسموح. | UNIQUE(product_id, variant_key) موجود؛ الواجهة لم تثبت. |
| R10 الإنجاز | قسم تحت المعاينة يعرض النسبة والخطوات الثماني: البيانات الأساسية، التصنيف والنوع، الألوان، المقاسات، المتغيرات، الباركود وSKU، الصور والإضافات، المراجعة والحفظ. | المعادلة لا تعتمد قبل اعتماد الحقول؛ لا نسبة وهمية. |
| R11 النواقص | خمس حالات: مطلوب يمنع الحفظ، اختياري غير مضاف، لا ينطبق، خطوة لم تبدأ، خطوة مكتملة؛ ERP28 للخصائص الإلزامية الناقصة عند النشر. | لا تُخترع قواعد إلزامية. |

### 9. ما يسلّمه الفريق قبل بدء التنفيذ
القرارات الأساسية R1–R11 واختيارات المالك بتاريخ 2026-12-02 معتمدة ولا يعاد طلب اعتمادها. المتبقي هو تحويلها إلى مواصفات تفصيلية وواجهات واختبارات: wireframe المعاينتين (R1)، حالات توزيع الألوان على الأجزاء (R2)، جرد QuickCreate الشامل وعقده في Step 0 (R3/R13)، تدفق اختيار المقاسات (R4)، دراسة GS1 (R6/R7)، تنفيذ قالب الطباعة في آخر تسليم CAT-02 واختبار HID/الإدخال اليدوي (R8)، قياس سقف المصفوفة (R9)، ومصفوفة الحقول الإلزامية والانطباق وفق نوع المنتج والجنس ومرحلة الحياة (R10/R11). تُحسم التفاصيل التنفيذية ضمن القرارات المعتمدة؛ لا يُسأل المالك إلا عن قرار منتج جديد أو مانع جوهري غير مغطى.

### مطابقة قاعدة البيانات وحدود الإثبات
- barcodes.source قيمته factory أو internal، وbarcode_type مستقل ويقبل EAN13/EAN8/UPC/UPCE/CODE128/CODE39/ITF14.
- barcodes_barcode_key يفرض التفرد العام؛ ux_barcodes_one_primary يفرض باركوداً أساسياً واحداً؛ ux_barcodes_one_active_internal يفرض داخلياً فعالاً واحداً؛ باركودات المصنع يمكن أن تتعدد.
- assign_internal_barcode(p_variant) موجودة وتتطلب catalog.manage. ACL يمنح EXECUTE لـauthenticated وservice_role ولا يمنحه لـanon.
- product_variants.sku فريد، وUNIQUE(product_id, variant_key) يمنع تكرار تركيبة المتغير.
- create_product_draft هي SECURITY INVOKER؛ ACL يمنح EXECUTE لـauthenticated وservice_role ولا يمنحه لـanon، والجسم يفرض catalog.manage. لا تختصر ذلك إلى authenticated فقط.
- هذه مطابقة بنيوية؛ لا تعني اختبار REST/JWT أو تنفيذ واجهة الطباعة/المسح/المعاينة.

### تعارضات وقرارها
قرار-73 السابق أجّل الطباعة إلى v2. قرار المالك الأحدث R8 ينقلها إلى V1؛ يُسجل ذلك كتعديل صريح لقرار-73، وليس كتعارض مفتوح. إلغاء ربط الباركود بالعبوة قرار R7.


---

## 11. توحيد قرارات المالك وخريطة CAT-02 — 2026-12-02

> **الأولوية:** هذا القسم يسجل القرارات الأحدث لصاحب المشروع ويحل محل أي وصف أقدم متعارض في الأقسام السابقة. لا يحذف التاريخ السابق؛ سجل التغييرات في [CAT-02_decisions_log.md](../../decisions/CAT-02_decisions_log.md). القاعدة الحية ثم DATA_MODEL هي مرجع الأعمدة والقيود (قرار-51). لا يُستنتج تنفيذ واجهة من وجود جدول أو RPC.

### 11.1 الغرض والنطاق

CAT-02 شاشة إنشاء وتحرير **الموديل**؛ المتغير هو وحدة المخزون التي تحمل SKU والباركود والوحدة والمقاس واللون. تشمل CAT-02: معالج الإنشاء، بيانات المنتج، الألوان ومكونات اللون لكل جزء، مجموعات ومقاسات المنتج، المتغيرات، SKU والباركود، صور المنتج وصور الألوان، الحقول الوصفية والخصائص، المعاينة الحية، حالة الإنشاء والنواقص، والمراجعة والحفظ والنشر/الأرشفة وفق دورة الحياة المعتمدة.

لا تعيد CAT-02 تعريف CRUD للماركات أو الألوان المرجعية أو أنظمة المقاسات أو الوحدات أو أنواع المنتجات؛ تستخدم شاشات CAT-07 ومراجعها عبر routes. التفاصيل المرجعية:
- [CAT-07 colors](CAT-07_colors.md): جدول `colors` والألوان المرجعية البسيطة.
- [CAT-07 size systems](CAT-07_size_systems.md): `size_systems` و`size_groups` و`sizes` و`size_ranges`.
- [CAT-07 units](CAT-07_units.md): `units`، ووحدة المتغير وصفية بلا تحويل.
- [CAT-07 product types](CAT-07_product_types.md): نوع المنتج وربطه بمجموعات المقاسات والخصائص.
- [CAT-07 brands](CAT-07_brands.md): نمط CRUD والمرجع الخاص بالماركات.
- [CAT-07 common rules](CAT-07_master_data_common.md): القواعد المشتركة للمكوّنات والصلاحيات والقوائم.
لا تنسخ قواعد CAT-07 هنا؛ هذا القسم يثبت فقط كيفية استهلاكها داخل CAT-02.

### 11.2 خريطة الشاشات والمسارات وحالتها

المسارات التالية هي خريطة التنقل المعتمدة. المسار لا يعني أن شاشة Flutter موجودة.

| الشاشة/المنطقة | المسار أو الموضع | الحالة الحالية | مسؤولية CAT-02 |
|---|---|---|---|
| قائمة المنتجات CAT-01 | `/catalog/products` | جزئي — توجد طبقة بيانات/مسار قائمة؛ راجع CAT-01 والكود | بحث وفتح الموديل فقط؛ لا تحرير تفاصيل المنتج |
| إنشاء منتج — المعالج | `/catalog/products/new` | غير منفذ كواجهة CAT-02 | خطوتان: أساسي، ثم جنس وتصنيفات |
| تفاصيل المنتج — الرأس | `/catalog/products/:id` | غير منفذ | الرأس الثابت، حالة التغييرات، زر الحفظ العام |
| تبويب الأساسي | `?tab=basic` | غير منفذ | بيانات الموديل الأساسية |
| تبويب الألوان | `?tab=colors` | جزئي على مستوى البيانات؛ واجهة CAT-02 غير منفذة | لون بسيط ثم محرر مركب 4b وربط الأجزاء |
| تبويب المقاسات | `?tab=sizes` | جزئي على مستوى الجداول/Domain؛ واجهة الاختيار غير مثبتة | اختيار مجموعة مركزية ومقاسات محددة |
| تبويب المتغيرات | `?tab=variants` | جزئي على مستوى schema/قيود التفرد؛ UI غير منفذ | إدارة المتغيرات ومصفوفة 5b |
| تبويب الباركود/الصور/الإضافي | `?tab=details` | جزئي على مستوى schema/RPC؛ UI غير منفذ | باركود المصنع والداخلي، المسح والطباعة، صور المنتج والألوان، والحقول الإضافية |
| المراجعة | `?tab=review` | غير منفذ | حالة الإنجاز والنواقص ومراجعة شروط الحفظ/النشر |
| المعاينة الحية | عمود جانبي على المكتب؛ أسفل مساحة العمل على الهاتف | غير منفذ | معاينتان منفصلتان للمنتج والمتغيرات |
| حالة الإنشاء والنواقص | أسفل المعاينة | غير منفذ | نسبة مشتقة من State، خطوات ونواقص بروابط |
| إدارة الماركات/الألوان/المقاسات/الوحدات/الأنواع | شاشات CAT-07 | متفاوتة؛ راجع ملفات CAT-07 | اختيار مرجعي عبر Route/QuickCreate، لا CRUD مكرر داخل CAT-02 |

مسارات ملفات Flutter المخططة وفق خريطة التنفيذ: `lib/app/features/catalog/products/details/` و`test/features/catalog/products/details/`. هذه مسارات متوقعة وليست دليلاً على وجود الملفات. يظل `CrudListScreen` و`AppFormDialog` وQuickCreate الحالي وAppTabs مراجع إعادة الاستخدام؛ لا تُنشأ بدائل موازية.

### 11.3 سير الإنشاء والتبويبات

1. **المعالج — الخطوة 1:** البيانات الأساسية اللازمة لإنشاء مسودة، ومنها اسم المنتج ونوعه والحقول الأساسية المتاحة.
2. **المعالج — الخطوة 2:** اختيار الجنس والتصنيفات. يجب إتمامها قبل تطبيق وراثة مجموعات المقاسات.
3. عند إتمام المعالج وحفظ المسودة، تُورّث مجموعات المقاسات المناسبة وفق نوع المنتج والجنس والتصنيفات. الوراثة مسؤولية التدفق/الخدمة؛ لا يوجد افتراض بوجود trigger ينسخ المقاسات تلقائياً. اختيار المستخدم الجزئي للمقاسات لا يتحول إلى نسخ كل مقاسات المجموعة.
4. بعد المعالج تفتح صفحة التفاصيل بالتبويبات بهذا الترتيب حصراً:

| الترتيب | التبويب | المحتوى |
|---|---|---|
| 1 | الأساسي | بيانات الموديل |
| 2 | الألوان | ألوان المنتج ومكونات كل جزء |
| 3 | المقاسات | مجموعات المنتج والمقاسات المختارة |
| 4 | المتغيرات | قائمة المتغيرات ومصفوفة التوليد 5b |
| 5 | الباركود/الصور/الإضافي | باركود المصنع والداخلي، صور المنتج والألوان، والحقول الإضافية |
| 6 | المراجعة | النواقص، التقدم، شروط الحفظ/النشر |

مخطط الخطوات الثماني في R10 **مؤشر تقدم** وليس تبويبات بديلة. لا يغيّر هذا الترتيب بسبب تقسيم العمل الداخلي.

### 11.4 حفظ واحد عام وسلوكه عند الفشل

- صفحة التفاصيل لها زر حفظ عام واحد؛ لا تحفظ كل تبويب على حدة ولا ترسل أقساماً متفرقة كنجاحات مستقلة.
- المطلوب RPC ذرية واحدة تجمع الحالة القابلة للتحرير لكل أقسام الصفحة. إما أن تنجح تغييرات قاعدة البيانات كلها أو تُلغى كلها. عند الفشل تبقى تعديلات المستخدم في حالة النموذج، وتظهر رسالة مترجمة مع تحديد القسم/الحقل، ويمكن إعادة المحاولة.
- لا يُعد `save_product_definition` الحالي تغطية كاملة لهذا القرار: B-42 يذكر `header, categories, genders, size_groups, sizes, colors, descriptive, attributes, option_values`، ولا يذكر المتغيرات أو الباركود أو metadata صور المنتج/الألوان ضمن الحمولة الموثقة. B-57 في BACKEND_REQUESTS يطلب مراجعة وتوسيع العقد مع الحفاظ على التوافق.
- إنشاء المسودة بالمعالج (`create_product_draft`) عملية إنشاء أولية منفصلة عن حفظ صفحة التفاصيل، واستخدام RPC هذه اختياري وفق B-49. لا تخلطها بزر حفظ الصفحة العام.
- ملفات الصور الثنائية تُرفع إلى Storage؛ معاملة قاعدة البيانات لا تجعل Storage جزءاً من transaction نفسها. يلزم من Backend تحديد staging/cleanup للملفات المرفوعة إذا فشل حفظ metadata؛ لا تدّعِ ذرية الملف الثنائي مع DB.
- لا تُحدّث حالة الحفظ إلى Saved قبل استجابة RPC الناجحة. عند تعارض `updated_at` تعرض حالة Conflict ولا تكتب فوق نسخة أحدث.
- حالة B-42: مطبّق ومختبَر SQL على مشروع الاختبار؛ غير متحقق REST/JWT. حالة B-57: طلب توسيع، لم يثبت تنفيذه.

### 11.5 المعاينة الحية

**الموضع:** عمود بجانب مساحة العمل على الكمبيوتر، وأسفل منطقة العمل على الهاتف. Windows يستخدم تخطيط المكتب عند اتساع النافذة، وتخطيطاً متراصاً عند ضيقها.

**المعاينتان مستقلتان:**
1. **معاينة المنتج:** الصورة الأساسية، الاسم، النوع، الماركة، رمز الموديل، وصف مختصر، أسماء الألوان/التركيبات ومكونات الأجزاء ونسبها، المقاسات المختارة، وصور الألوان.
2. **معاينة المتغيرات:** جدول مستقل على الويب/Windows وبطاقات على الهاتف؛ يعرض SKU واللون/الجزء والمقاس والوحدة والباركود الأساسي والحالة.

| تعديل المستخدم | أثره على معاينة المنتج | أثره على معاينة المتغيرات |
|---|---|---|
| الاسم/الصورة/النوع/الماركة/الوصف | تحديث مباشر | لا يغيّر هوية الصفوف |
| `model_code` | تحديث الرمز المعروض | يعيد اقتراح SKU للصفوف التي لم يعدل المستخدم SKU فيها يدوياً |
| ربط لون/تركيبة بجزء | تحديث تسمية الجزء ومكوناته | تحديث تسمية اللون وSKU المقترح للصفوف المتأثرة |
| نسبة مكون اللون | تعرض النسبة بجانب اسم اللون فقط | تتحدث بيانات اللون؛ لا متوسط HEX |
| مجموعة/مقاس | تحديث المقاسات الظاهرة | تحديث خيارات التوليد والصفوف الناتجة دون إنشاء تركيبات غير محددة |
| SKU يدوي | لا أثر | يتغير الصف المحدد فقط ولا يُستبدل بتوليد تلقائي |
| باركود أو صورة لون | تحديث العنصر المرتبط | تحديث صف المتغير/اللون المرتبط |

| الحالة | معاينة المنتج | معاينة المتغيرات |
|---|---|---|
| فارغ | عناصر placeholder مترجمة بلا بيانات وهمية | لا صفوف؛ شرح أن المتغيرات لم تُنشأ |
| جزئي | تعرض الحقول المدخلة وتوضح ما لم يكتمل دون اعتباره خطأ تلقائياً | تعرض التركيبات/الصفوف الموجودة فقط |
| مكتمل | تعرض كل الحقول المطلوبة والمنطبقة | تعرض جميع المتغيرات المنشأة فعلياً |

المعاينة مشتقة من State ولا تنفذ استدعاء شبكة ولا تحفظ. الرموز وSKU والباركود والأرقام تعرض LTR وبأرقام غربية وخط ثابت العرض. لا يُحسب متوسط لوني للتركيبات؛ العرض هو الاسم والنسب فقط.

### 11.6 الألوان: التركيبة وربطها بالأجزاء

#### أ. اللون النهائي/المركب داخل المنتج

- اللون المرجعي البسيط يأتي من `colors` في CAT-07.
- `product_colors.name` هو اسم اللون النهائي/التركيبة الخاصة بالمنتج.
- `product_color_components` تحفظ مكونات اللون النهائي: `product_color_id`, `color_id`, `part_name`, `percentage`, `is_primary`, `sort_order`.
- **`part_name` تسمية نصية فقط للقسم/الجزء**؛ ليست مفتاحاً أجنبياً ولا جدول أجزاء ولا كيان لون مستقل. أمثلة تسمية: «الجسم»، «الأكمام»، «الياقة». عندما تكون `part_name IS NULL` فالتركيبة تنطبق على القطعة كلها وفق DATA_MODEL.
- القاعدة تفرض أن مجموع `percentage` يساوي 100 لكل جزء، وتمنع تكرار اللون داخل الجزء نفسه عبر القيد الفريد. النسبة موجبة ولا تتجاوز 100، واللون يجب أن يكون مرجعاً صالحاً؛ التحقق من فعالية اللون يُراجع وفق trigger/العقد ولا يُستبدل بتحقق واجهة فقط.
- لا يوجد في المخطط الموثق جدول منفصل لتركيبات ألوان عامة قابلة لإعادة الاستخدام بين المنتجات. إن كان المطلوب كتالوجاً عالمياً مستقلاً للتركيبات، فهذا سؤال مفتوح ولا يُفترض وجوده.
- المعاينة تعرض اسم التركيبة ومكونات كل جزء ونسبها فقط؛ لا متوسط HEX ولا لون اصطناعي مشتق.

#### ب. ربط الألوان بأجزاء المنتج — أمثلة

| الحالة | مثال بيانات | التمثيل |
|---|---|---|
| لون واحد لكل القطع | اسم اللون النهائي «أسود»؛ مكوّن أسود 100% و`part_name=NULL` | لون واحد ينطبق على كامل القطعة |
| لون مستقل لكل قطعة | الجسم: أزرق 100%؛ الأكمام: أبيض 100% | صفان/مجموعتان منفصلتان باستخدام `part_name` كتسمية «الجسم» و«الأكمام» |
| منتج مختلط: جزء بسيط وآخر مركب | الجسم: أخضر 100%؛ الأكمام: أزرق 60% + أبيض 40% | قسم الجسم له مكون بسيط؛ قسم الأكمام له مكونان ونسبتهما 100% |

الأمثلة توضيحية وليست سجلات فعلية. لا يفترض أن كل الأجزاء تستخدم التركيبة نفسها. طبقة البيانات جاهزة للمكونات والنسب؛ واجهة اللون البسيط في الخطوة 4، ومحرر المركب في الخطوة 4b ضمن V1. يجب إرسال مجموعة مكونات الجزء كوحدة متسقة، لأن trigger النسب قد يرفض الحالة الوسيطة عند الكتابة صفاً صفاً.

### 11.7 الإضافة السريعة العامة QuickCreate

**القرار المعتمد: النمط المختلط حسب الحقل (R3/R13).** يمدد QuickCreate الموجود ولا يُعاد بناؤه من الصفر. الكيان البسيط القابل للإضافة مباشرة يستخدم حواراً/إضافة سريعة؛ الكيان المتشعب يستخدم محرره المتخصص؛ القيمة المشتقة/الحسابية لا تنشأ كسجل مرجعي؛ والكيان الذي يملكه Feature آخر يفتح عبر Route وفق ADR-0004. لا يُفرض حوار واحد على كل الكيانات ولا Route لكل شيء.\n\nالعقد الموحد يشمل: بحثاً نصياً، فلاتر مناسبة لنوع المرجع، ترتيباً واضحاً، اختياراً مفرداً/متعددًا بحسب الحقل، عرض المختار وإزالته، فتح إضافة جديدة حيث يسمح التصنيف، استعادة مدخلات صفحة المنتج وحالة المستدعي بعد الرجوع، وتحديث lookup وإظهار العنصر الجديد/اختياره بعد الإضافة. لا تُفقد قيم النموذج غير المحفوظة.\n\n**قاعدة منتقيات الاختيار (إلزامية لكل CAT-02):** كل منتقي مرجعي طويل أو غير محدود يقدم بحثاً بالاسم المحلي والاسم البديل/الكود عند توفره. يقدم فلاتر سياقية فقط عندما تكون لها قيمة بيانات حقيقية، وترتيباً افتراضياً ثابتاً ومعلناً. القوائم الكبيرة تستخدم بحثاً/فلترة/ترتيباً خادمياً وصفحات؛ لا فرز أو فلترة محلية لصفحة جزئية من بيانات الخادم. القوائم الصغيرة المحدودة يمكن أن تبحث/ترتب محلياً. منتقيات AppChipSelect القصيرة تبقى دون بحث إلزامي فقط إذا كانت كل الخيارات ظاهرة ومحدودة. لا يؤدي البحث/الفلترة إلى إزالة الاختيارات المحددة.

| الحقل/الكيان | التصنيف | سلوك الإضافة/الاختيار |
|---|---|---|
| الماركة | قابل للإضافة المباشرة | اختيار مفرد؛ شاشة CAT-07 عبر QuickCreate أو Route |
| نوع المنتج | قابل للإضافة المباشرة مع أثر قفل | اختيار مفرد؛ بعد وجود متغير/قيم خصائص يصبح غير قابل للتغيير |
| التصنيفات | يحتاج آلية مختلفة | اختيار شجري متعدد؛ Route لشاشة التصنيفات إذا تعارض مع ADR-0004 |
| الجنس | قابل للإضافة المباشرة كمرجع فقط | اختيار متعدد من جدول CAT-07؛ لا إنشاء مخصص داخل المنتج |
| بلد المنشأ | قابل للإضافة المباشرة | اختيار مفرد من المرجع |
| اللون البسيط | قابل للإضافة المباشرة | اختيار لون لكل جزء/لون نهائي |
| تركيبة اللون ومكوناتها | يحتاج آلية مختلفة | محرر متخصص، وليس QuickCreate سجل لون بسيط |
| مجموعة المقاسات | يحتاج آلية مختلفة | اختيار مجموعة مركزية فقط؛ لا مجموعة خاصة بالمنتج |
| المقاسات | قابل للإضافة المباشرة | متعدد؛ اختيار جزئي وخارج اقتراح النوع |
| الوحدة | قابل للإضافة المباشرة | مفرد مرة واحدة في نافذة توليد المتغيرات |
| الخصائص وتعريفاتها | يحتاج آلية مختلفة | تعتمد على نوع المنتج وCAT-07؛ لا تنشأ كحقل نصي عام |
| قيم الخصائص | يحتاج آلية مختلفة | قيم typed مرتبطة بتعريف الخاصية |
| SKU | مشتق/حسابي | يقترح من model_code-color-size ويقبل التعديل |
| الباركود | يحتاج آلية مختلفة | إدخال مصنع أو توليد/تعديل داخلي؛ لا يُعامل كمرجع QuickCreate |
| `part_name` | تسمية إدخال وليست كياناً مرجعياً | قيمة نصية للقسم؛ لا زر إضافة سجل |
| `percentage` | قيمة رقمية محكومة | تحقق مجموع كل جزء = 100 |
| نسبة الإنجاز/عدد المتغيرات/عدد الصور | مشتق/حسابي | لا يُنشأ كسجل مرجعي |

**زر الإضافة — اقتراح تنفيذي بانتظار تثبيت التفاصيل:** يوضع إجراء «+ إضافة» ملاصقاً لحقل الاختيار أو في نهاية قائمة نتائج المنتقي، كإجراء صغير واضح وليس زر إجراء رئيسياً. يُظهر فقط عندما يملك المستخدم `catalog.manage` والكيان المستهدف يسمح بالإنشاء؛ وإلا لا يظهر في وضع العرض. عند تعارض الاستيراد المباشر بين Features، ينتقل المستخدم إلى Route شاشة الإضافة ويعود مع تحديث القائمة دون فقد حالة النموذج. شكل الزر الدقيق وطريقة إدخال كل نوع حقل من الأسئلة المفتوحة، ولا تُنشأ صلاحية مستقلة.

### 11.7.1 عقد البحث والفلترة والترتيب في حقول الاختيار\n\n- البحث محلياً في الخيارات المحملة أو خادمياً للقوائم الكبيرة؛ يشمل الاسم والكود والاسم البديل/الترجمة حيث تتوفر، مع debounce وحالات تحميل/لا نتائج/خطأ.\n- الفلاتر سياقية وفق بيانات الكيان (نشط، أب/فرع، نوع، جنس، مجموعة مقاسات) وتظهر كقيم قابلة للمسح؛ لا تُخترع فلاتر شكلية ولا تسقط عند تغيير البحث.\n- ترتيب افتراضي ثابت ومعلن: sort_order ثم الاسم، أو الاسم المحلي عند غياب sort_order. القوائم الكبيرة server-side مع pagination ومعرف فاصل وNULLS LAST؛ يمنع الفرز/الفلترة المحلية لصفحة جزئية.\n- الاختيار مفرد/متعدد بحسب العلاقة؛ البحث لا يمحو المختارات. تظهر المختارات في ملخص مستقل مع إزالة فردية ومسح الكل حيث يناسب.\n- بعد QuickCreate تحدث الخيارات؛ يختار العنصر الجديد للحقل المفرد ويضاف للمتعدد دون إلغاء الاختيارات السابقة.\n- لوحة المفاتيح (↑/↓/Enter/Escape)، Semantics، حد لمس 44، RTL/LTR، وحالات تحميل/فشل/لا نتائج.\n- حدود Core الحالية: SearchableDropdown يدعم البحث المحلي/الخادمي وonQueryChanged وonAddNew؛ AppChipSelect بحثه المحلي اختياري؛ SortPanel للفرز المتعدد. هذا لا يثبت تفعيلها في كل منتقي CAT-02 أو وجود فلاتر سياقية؛ يثبت ذلك جرد الخطوة 0 واختبارات كل منتقي.\n\n### 11.8 الباركود وSKU والمسح والطباعة

| المفهوم | المعنى | قابلية العرض/التعديل |
|---|---|---|
| باركود المصنع | قيمة واردة من المورد، `source='factory'` | يظهر للمستخدم ويمكن إضافته وتعديله وتعطيله؛ يسمح بأكثر من واحد للمتغير |
| الباركود الداخلي | قيمة تعتمدها المنشأة، `source='internal'` | يظهر للمستخدم ويمكن توليده ثم تعديله؛ قيد القاعدة يسمح بباركود داخلي فعال واحد لكل متغير |
| SKU | معرف المتغير داخل المخزون، وليس باركوداً | يقترح `model_code-color-size`، يعرض ويقبل التعديل |

- `source` يميز factory/internal؛ `barcode_type` يصف symbology مثل EAN13/EAN8/UPC/UPCE/CODE128/CODE39/ITF14. لا تخلط الحقلين.
- كل باركود فريد عالمياً؛ لكل متغير باركود أساسي واحد. لا يوجد مصدر ثالث `package` ولا علاقة بالعبوة.
- الإدخال اليدوي هو المسار الأساسي والمتاح دائماً لإضافة باركود المصنع أو الداخلي؛ المسح وسيلة إدخال إضافية اختيارية، وتبدأ V1 بدعم قارئ HID، ولا يُشترط المسح لإكمال المهمة. بعد قراءة القيمة يبحث التطبيق عن `barcodes.barcode` دون افتراض المصدر، ثم يفتح المتغير المرتبط. التكرار المتتابع لسطر بيع (قرار-41) خارج نطاق CAT-02.
- توليد الداخلي يستخدم `assign_internal_barcode(p_variant)`؛ ACL الموثق يمنح EXECUTE لـ`authenticated` و`service_role` ولا يمنحه لـ`anon`، وجسم الدالة يفرض `catalog.manage`. هذا وصف بنيوي لا يثبت REST/JWT.
- GS1 دراسة فقط. لا GTIN إلزامي للداخلي، ولا ادعاء بأن الرمز الداخلي صالح للتداول خارج المنشأة. لا تُستخدم بادئة GS1 ولا رقم تحقق قبل إثبات الترخيص واعتماد نطاق التداول.
- الطباعة ضمن V1 وهي آخر تسليم وظيفي في مرحلة CAT-02 بعد اكتمال الإدخال اليدوي والتحقق والمسح. يعتمد V1 قالب طباعة متصفح بسيطاً ومحتوى متوسطاً: الباركود + SKU + اسم المنتج + اللون + المقاس. لا يتطلب من المستخدم اختيار SDK أو طابعة في تدفق المنتج، ولا تعد الطباعة شرطاً لحفظ المنتج أو نشره. ينفذ التحقق الفعلي على الويب وفق V1_SCOPE؛ دعم الهاتف وWindows يتطلب تنفيذ واختبار Platform منفصلين.

### 11.9 المتغيرات والمصفوفة

- الويب وWindows: جدول؛ الهاتف: بطاقات.
- المصفوفة في الخطوة 5b: صفوف للألوان وأعمدة للمقاسات، وكل خلية قابلة للتحديد بعلامة صح.
- يمكن إيقاف صف كامل أو عمود كامل أو خلية واحدة. لا ينشأ إلا ما بقي محدداً؛ 4 ألوان × 5 مقاسات لا يعني إنشاء 20 متغيراً تلقائياً.
- إذا كان نوع المنتج يتطلب وحدة، يختار المستخدم الوحدة مرة واحدة في نافذة التوليد وتطبق على المتغيرات الناتجة كلها؛ أما الأنواع التي لا تتطلب وحدة فتسمح بغيابها.
- يسمح بمنتج ذي متغير واحد؛ لا يُفرض تعدد المتغيرات.
- `UNIQUE(product_id, variant_key)` يمنع تكرار تركيبة المتغير في قاعدة البيانات؛ تعرض الواجهة رسالة مفهومة عند 23505 ولا تخفف القيد.
- `variant_key` يحسبه trigger؛ لا يرسله العميل. `sku` فريد وفق المخطط.
- تعديل المتغير يعتمد على حالته واستخدامه. إذا استُخدم في حركة مخزون فلا تعدّل الحقول الحرجة قبل تعريف موثوق من Backend للحقول المسموحة؛ هذا الحد التفصيلي مفتوح.
- المصفوفة تبدأ بعد اعتماد المعاينة الحية وقواعد الألوان؛ لا تنشئ مولداً موازياً للمتغيرات القائمة.

### 11.10 مجموعات المقاسات

- مجموعات المقاسات مركزية فقط عبر CAT-07؛ لا إنشاء مجموعة خاصة بمنتج.
- نوع المنتج يقترح المجموعة المناسبة، مع مراعاة الجنس وروابط النوع، لكن يستطيع المستخدم اختيار مجموعة مركزية أخرى مناسبة.
- يسمح باختيار بعض المقاسات فقط؛ لا ينسخ كل المقاسات تلقائياً إذا اختار المستخدم جزءاً منها.
- المقاس غير الموجود يضاف في شاشة مجموعة المقاسات المركزية باستخدام QuickCreate/Route ثم تعاد قراءة خيارات المنتج.
- عند الحفظ تُورّث روابط المجموعات/المقاسات المختارة للمنتج، مع احترام الجنس والتصنيفات. لا يوجد افتراض بأن قاعدة البيانات تنفذ الوراثة تلقائياً.
- لا تُكرر مواصفات الأنظمة والمجموعات والمقاسات؛ المرجع CAT-07_size_systems.md.

### 11.11 نسبة الإنجاز والنواقص والصور

[
\text{نسبة الإنجاز} =
\frac{\text{الحقول والخطوات الإلزامية المنطبقة المكتملة}}
{\text{الحقول والخطوات الإلزامية المنطبقة}}
\times 100
]

- تحسب النسبة من State في الواجهة ولا تنتظر RPC الحفظ.
- الحقول الاختيارية وغير المنطبقة لا تدخل المقام أو البسط.
- حتى اعتماد مصفوفة الحقول الإلزامية والمنطبقة، تعرض الواجهة «—» لا نسبة تخمينية.
- الخطوات الثماني للمؤشر: (1) البيانات الأساسية، (2) التصنيفات والنوع، (3) الألوان، (4) المقاسات، (5) المتغيرات، (6) الباركود وSKU، (7) الصور والإضافات، (8) المراجعة والحفظ.
- تقرير النواقص يعرض خمس حالات: إلزامي يمنع الحفظ؛ اختياري لم يضف؛ لا ينطبق؛ خطوة لم تبدأ؛ خطوة مكتملة. كل عنصر قابل للنقر وينقل المستخدم إلى حقل/تبويب عبر معرف هدف ثابت.
- صور المنتج وصور الألوان كلاهما جزء من خطوات الإنشاء؛ لا تعامل صور الألوان كملحق خارج التقرير.
- `product_missing_required` وERP28 يدعمان التحقق من النواقص/النشر، لكن قواعد كل حقل في UI لا تُخترع من وجود الدالة. يلزم اعتماد قائمة الإلزام والانطباق.

### 11.12 الصلاحيات ودورة الحياة وقفل النوع

- القراءة لأي مستخدم `authenticated` وفق RLS.
- كل كتابة تتطلب `catalog.manage`; لا صلاحية جديدة. إظهار/إخفاء الأزرار ليس بديلاً عن RLS/التحقق في الدالة.
- يقفل `product_type_id` بعد وجود متغيرات أو قيم خصائص (`product_attribute_values` أو `product_option_values`). قبل ذلك لا يسمح بالتغيير إلا مع تأكيد وحماية علاقات البيانات.
- دورة الحياة في نطاق هذا القرار: أرشفة واستعادة فقط؛ لا حذف فعلي للمنتج ولا إلغاء نشر إلى مسودة ضمن CAT-02. لا تضف انتقالات غير معتمدة.
- حالة المنتج الحالية في schema/الحراس توثق منفصلة عن واجهة الأفعال؛ يلزم مواءمة الانتقالات الفعلية مع هذا القرار قبل التنفيذ.

### 11.13 اختلاف العرض بين الويب والهاتف وWindows

| المنصة | توزيع منطقة العمل والمعاينة | المتغيرات | الإدخال/المسح والطباعة |
|---|---|---|---|
| الويب | مساحة عمل ومعاينتان في عمود جانبي عند العرض الكافي؛ تتكدس أسفلها عند ضيق الحاوية | جدول | قدرات عبر Core/Platform؛ الطباعة ضمن V1، لا ادعاء لطابعة غير مختبرة |
| الهاتف | نموذج أولاً، ثم معاينة المنتج والمتغيرات أسفل النموذج | بطاقات | الإدخال اليدوي أولاً؛ دعم قارئ/كاميرا يتطلب Adapter معتمد |
| Windows | تخطيط المكتب عند اتساع النافذة، ومكدس عند الضيق | جدول | لا تنفيذ خاص بالطابعة قبل اعتماد جهاز/مسار |

V1_SCOPE الحالي يجعل الويب منصة البناء والتحقق الأولى ويطلب قابلية نقل الكود للهاتف وWindows دون ادعاء دعمهما قبل البناء والاختبار. مطلب المنصات الثلاث يوثق هنا كهدف تصميم؛ تغيير بوابة V1 يحتاج قراراً صريحاً بتعديل قرار-64/82.

### 11.14 جدول R1–R11: المخرج والحالة والملف المسؤول

| القرار | المطلوب | المخرج المنتظر | الحالة التوثيقية | الملف المسؤول |
|---|---|---|---|---|
| R1 | المعاينة الحية | Wireframe، حالات الحقول، أثر التعديلات | موثق؛ UI غير منفذ | CAT-02 |
| R2 | الألوان والقطع | قواعد بسيطة/مركبة وثلاث حالات | موثق؛ UI غير منفذ | CAT-02 + DATA_MODEL |
| R3 | QuickCreate | عقد موحد وتصنيف حقول وصلاحيات | موثق جزئياً؛ تعميم الحقول غير مكتمل | CAT-02 + CORE_USAGE |
| R4 | المقاسات | مجموعات مركزية واختيار جزئي وخارج الاقتراح | موثق مع إحالة CAT-07؛ UI غير منفذ | CAT-02 + CAT-07_size_systems |
| R5 | الصلاحيات | read authenticated / write catalog.manage | معتمد؛ API/JWT ليس مثبتاً هنا | DATA_MODEL + CAT-02 |
| R6 | SKU والباركود | فصل المفاهيم، التوليد والتعديل والمسح | schema جزئي/منفذ؛ UI غير منفذ | DATA_MODEL + BACKEND_REQUESTS |
| R7 | GS1 | دراسة وحدود GTIN | القرار موثق؛ الدراسة التفصيلية مؤجلة | CAT-02 |
| R8 | الطباعة والمسح | V1 scope + Core/Platform contract | نطاق V1 موثق؛ أجهزة الطباعة غير محددة | V1_SCOPE + CAT-02 |
| R9 | المتغيرات | مصفوفة 5b والتحديد الانتقائي | قيود DB موجودة؛ UI غير منفذ | CAT-02 + DATA_MODEL |
| R10 | الإنجاز | معادلة ومخطط ثماني خطوات | المعادلة موثقة؛ النسبة «—» حتى اعتماد الإلزام | CAT-02 |
| R11 | النواقص | خمس حالات وروابط الحقول | الحالات موثقة؛ مصفوفة الإلزام مفتوحة | CAT-02 |

### 11.15 قرارات مؤجلة وأسئلة عند بدء الكود

لا تُحسم هذه النقاط بالاستنتاج:

| الموضوع | الخياران | التوصية المؤقتة |
|---|---|---|
| هل تركيبة اللون تُعاد استخدامها بين منتجات مختلفة ككيان كتالوج مستقل؟ | (أ) تبقى تركيبة مرتبطة بـ`product_colors`؛ (ب) كيان مركزي reusable | (أ) يطابق schema الحالي؛ لا يطلب جدول جديد حتى قرار صريح |
| قاموس `part_name` | حُسم: نص حر مع اقتراحات اختيارية دون FK (C). | يعتمد؛ لا جدول أجزاء ولا FK. |
| SKU عند غياب أحد الأجزاء | حُسم باعتماد المالك: اقتراح من الأجزاء المتاحة وإضافة معرف ثابت للجزء الناقص، مع السماح بالتعديل اليدوي (C). | يعتمد هذا السلوك؛ يثبت شكل المعرف الثابت في اختبار uniqueness ولا يُسأل المالك مجدداً. |
| حقول إلزامية الإنجاز | حُسم: الإلزامية حسب نوع المنتج والجنس ومرحلة دورة الحياة (C). | يصمم جدول الانطباق؛ تبقى النسبة «—» حتى اعتماد القائمة التفصيلية. |
| الطابعة والملصق | حُسم V1: قالب متصفح بسيط ومحتوى متوسط (باركود + SKU + اسم المنتج + اللون + المقاس)، والطباعة آخر تسليم وظيفي في CAT-02. | لا SDK خاصاً ولا سؤالاً إضافياً في تدفق المنتج؛ اختيار المقاس الفيزيائي يثبت ضمن اختبار قالب الطباعة/الطابعة المتاحة. |
| طريقة المسح | حُسم V1: إدخال يدوي دائماً، والمسح الإضافي عبر HID أولاً؛ الكاميرا خارج النطاق الحالي ما لم تظهر حاجة موثقة. | لا يُشترط المسح لإضافة الباركود أو إكمال المنتج. |
| قفل حقول المتغير المستخدم | حُسم: قفل الحقول المؤثرة فقط بعد استخدام المتغير في حركة مخزون، مع السماح بالحقول غير المؤثرة. | Backend يحدد الحقول الحرجة ويطبق الحماية؛ لا إعادة سؤال المالك. |
| بوابة الهاتف وWindows | حُسم: V1 ويب مع قابلية نقل، وفق V1_SCOPE الحالي. | لا إعلان دعم قبل البناء والاختبار المنفصلين. |



### 11.16 بوابة الأسئلة عند الوصول إلى التنفيذ

هذا القسم يضبط توقيت الأسئلة ولا يفتح استبياناً جديداً الآن:
- لا تُرسل أسئلة التفاصيل المتبقية للمالك أثناء إغلاق التحليل الحالي.
- لا يُسأل المالك مجدداً عن القرارات التي حسمها في 2026-12-02؛ يعتمد الفريق الخيارات المسجلة أدناه. يُرفع سؤال جديد فقط إذا ظهر تعارض لا يمكن حله من القرارات أو مانع تقني/قانوني/أمني يتطلب قرار مالك.
- لا يُعاد سؤال المالك عن قرارات النطاق المحسومة: المعاينتان منفصلتان (R1)، المصفوفة الانتقائية لا تفرض حاصل الضرب (R9)، المصدران factory/internal بلا package (R6/R7)، والمسح والطباعة ضمن V1 (R8)، ومجموعات المقاسات مركزية (R4).
- تفاصيل التنفيذ التي لا تغير قرار المنتج (مثل اختبار قالب الطباعة، قياس سقف التوليد، وقائمة الحقول المنطبقة) يعالجها الفريق وفق القرارات المعتمدة ويوثق نتائجها؛ لا تتحول تلقائياً إلى أسئلة للمالك.
- لا يمنع انتظار الإجابات استكمال توثيق عقود Backend الثابتة؛ لكنه يمنع اختراع تفاصيل UX أو أجهزة أو قواعد إلزام لم يعتمدها المالك.


### 11.17 قرارات واجهة CAT-01/CAT-02 المعتمدة — 2026-12-02

هذا القسم يثبت قرارات المالك التي تربط تصميم Figma بخريطة L2، ويحل أي صياغة أقدم تعرضها كأسئلة مفتوحة. المرجع البصري التفصيلي في `docs/design/CAT-01_CAT-02_UI_BUILD_SPEC.md`؛ هذا الملف يثبت قواعد المنتج والسلوك فقط.

| الموضوع | القرار المعتمد | قاعدة السلوك |
|---|---|---|
| المراحل والتبويبات | خمس مراحل بصرية كما في Figma، وستة تبويبات وظيفية كما في L2 | المراحل تجميع بصري فقط. ترتيب التبويبات: `basic → colors → sizes → variants → details → review`. مؤشر الإنجاز ذو ثماني خطوات مستقل. |
| تغيير الجنس أو التصنيف بعد وجود مقاسات | يعرض النظام المقاسات الحالية والمقترحة ويختار المستخدم ما يحتفظ به أو يضيفه | لا حذف ولا استبدال ولا إعادة نسخ تلقائية. لا يطبق التغيير قبل تأكيد الاختيار، ويحافظ على المقاسات الحالية ما لم يختر المستخدم خلاف ذلك صراحة. |
| استعادة منتج مؤرشف | الاستعادة تعيد المنتج دائماً إلى `draft` | لا يستعيد حالة `published` السابقة تلقائياً؛ يلزم المرور بمراجعة النشر وشروطه من جديد. |
| بطاقة الجاهزية | `inverseSurface` و`onInverseSurface` | مقاطع التقدم تستخدم `inversePrimary`، مع احترام تعريفات الوضع الفاتح والداكن في Design System. |
| شارات الحالة | `draft=warning`, `published=success`, `archived=neutral` | الحالة تظهر بنص/أيقونة مع اللون، ولا يعتمد تمييز الحالة على اللون وحده. |

لا تعني هذه القرارات أن الواجهة منفذة أو مختبرة. أي وصف سابق في الملاحق أو الجداول يعرض هذه النقاط كغير محسومة يُقرأ كتاريخ فقط، وهذا القسم هو القاعدة الأحدث. تفاصيل التخطيط والتوزيع لا تكرر هنا؛ موضعها الوحيد مواصفة UI Build Spec.


### 11.18 نتائج تحقق V7/V8 على قاعدة الاختبار — 2026-12-09

**نطاق الدليل:** اختبارات SQL داخل transaction أُلغي في نهايتها، بدور `authenticated` وحساب يملك `catalog.manage`. بعد rollback بقيت القاعدة كما كانت: 4 منتجات وصفر صفوف اختبار. هذه نتائج SQL فقط؛ لم يُختبر REST/PostgREST مع JWT.

**V7 — انتقالات الحالة:**

| العملية | نتيجة SQL |
|---|---|
| INSERT مباشر بــ`published` | مرفوض ERP29 |
| `draft → published` بلا نواقص | ينجح |
| `draft → published` مع خاصية إلزامية ناقصة | مرفوض ERP28 مع اسم الخاصية |
| `published → archived` | ينجح |
| `archived → draft` | ينجح |
| `archived → published` مباشرة | تسمح به القاعدة؛ لا تعرضه واجهة CAT-02 |
| `published → draft` | تسمح به القاعدة؛ لا تعرضه واجهة CAT-02 |
| حالة غير معروفة | مرفوضة CHECK (23514) |
| PATCH بشرط حالة متوقعة خاطئ | صفر صفوف |
| UPDATE دون `catalog.manage` | صفر صفوف بصمت؛ INSERT مرفوض بـRLS |

صفر صفوف في PATCH لا يثبت وحده تعارض الحالة؛ قد يدل أيضاً على غياب صلاحية الكتابة. لذلك لا تعرض الواجهة «تغيرت الحالة» إلا بعد إعادة قراءة تؤكد أن الحالة الحالية اختلفت عن الحالة المتوقعة. إذا تعذر إثبات السبب، تعرض رسالة محايدة تطلب التحقق من الصلاحية وإعادة التحميل.

**V8 — قيم الخصائص على منتج منشور:** تعديل القيمة مسموح؛ القيمة ذات النوع الخاطئ مرفوضة ERP27؛ حذف قيمة خاصية إلزامية من منتج منشور مسموح ويترك المنتج منشوراً مع نقص `missing_required=1`. حارس `product_attribute_value_guard` لا يفحص حالة المنتج. هذه ملاحظة سلوك قاعدة مثبتة باختبار SQL، وليست حماية تنفذها الواجهة.

**فجوة Backend — تغيير نوع المنتج:** تغيير `product_type_id` لمنتج منشور إلى نوع يتطلب خاصية إلزامية ينجح في اختبار SQL رغم بقاء المنتج `published` وظهور النقص. السبب المبلغ عنه أن `product_publish_guard` من نوع BEFORE UPDATE يستدعي `product_missing_required(new.id)` التي تقرأ النوع القديم من الجدول أثناء تنفيذ trigger. يسجل الإصلاح كطلب Backend: فرض قفل النوع وفق D-02-09 بعد وجود متغيرات أو قيم خصائص، وعند السماح بتغيير النوع يجب أن يعتمد التحقق على `NEW.product_type_id` لا قيمة الصف القديمة. لا يعالج ذلك في Flutter ولا يطبق ضمن هذا الفرع على قاعدة البيانات.

**غير مثبت:** REST/JWT، أثر سحب الصلاحية أثناء جلسة فعلية عبر PostgREST، وقياس `updated_at` بين طلبات مستقلة. استنتاج `updated_at` مبني على كود trigger كما ورد في نتيجة الفحص، وليس قياساً من transaction واحدة.


## 12. توحيد عرض المرحلة الأولى وملكية البيانات (UI-05)

يعتمد الاستوديو في المرحلة البصرية الأولى ثلاثة تبويبات فرعية كما في Figma، لكنها **مجموعات تنقل/عرض** وليست تبويبات L2 جديدة:

| المجموعة الفرعية | الكتل | المالك الوظيفي |
|---|---|---|
| المعلومات الأساسية ومكان المنتج في الكتالوج | 01.1 + 01.2 | basic |
| التصنيف الوصفي وتركيبة الخامات | 01.3 + 01.4 | details/section=descriptive |
| خصائص نوع المنتج والإعدادات المتقدمة | 01.5 + 01.6 | details/section=attributes |

تحتفظ الصفحة بستة تبويبات L2 بالترتيب المعتمد، ولا يؤدي هذا التجميع إلى تكرار الحقول أو إنشاء محررات/كيانات جديدة. كل حقل له مالك تحرير واحد؛ W1 يلتقط مدخلات الإنشاء فقط، ثم يصبح محرره المستمر في موضعه المحدد أعلاه. إذا كان الحقل قد أُدخل في W1 (مثل authenticity_status) فلا يظهر محرراً مكرراً في 01.1؛ يكون موضع تحريره بعد الإنشاء 01.6. slug يولد عند الإنشاء ويحرر في 01.6.

### 12.1 خريطة البيانات والعلاقات التي يجب أن تعكسها الواجهة

| مجموعة العرض | جداول المنتج/الربط | مرجع البيانات | المعنى والعلاقة |
|---|---|---|---|
| 01.1 | products | product_types, brands, countries | نوع المنتج يحدد الخصائص المتاحة/الإلزامية واقتراح مجموعات المقاسات؛ الماركة والبلد اختياريان. |
| 01.2 | product_categories, product_genders | categories, genders | تصنيف أساسي واحد وتصنيفات إضافية؛ أجناس متعددة. الجنس ليس تصنيفاً، ويؤثر مع النوع في اقتراح مجموعة المقاسات. |
| 01.3 | product_age_groups, product_seasons, product_collections, product_sports, product_tags, product_fabrics, product_care_instructions | جداول المراجع المقابلة | روابط typed مستقلة؛ فشل lookup لا يمحو بقية الاختيارات. |
| 01.4 | product_materials | materials | خامات مع نسب مجموعها 100%؛ منفصلة عن نوع القماش. |
| 01.5 | product_attribute_values | attributes, product_type_attributes, options | نوع المنتج يحدد تعريفات الخصائص وis_required؛ المنتج يخزن القيم typed فقط. |
| 01.6 | حقول products.slug, products.authenticity_status | قواعد slug وحالات الأصالة | إعدادات للمنتج وليست CRUD مرجعياً؛ محرر وحيد لكل حقل. |

**اعتمادات البيانات الحرجة:**
- النوع ← تعريفات الخصائص المطلوبة (product_type_attributes) + اقتراح مجموعات المقاسات (product_type_size_groups).
- النوع + الجنس ← المجموعة الافتراضية المقترحة؛ علاقة الجنس في جدول اقتراح مجموعات النوع قد تكون محددة أو عامة (gender_id IS NULL).
- التصنيف الأساسي منفصل عن الأجناس؛ لا يُخزن أي منهما كنص حر. منتقي الأساسي يعرض التصنيفات المختارة فقط. أول تصنيف يصبح أساسياً تلقائياً؛ إذا أزيل الأساسي وبقي أكثر من تصنيف يُطلب اختيار بديل قبل الحفظ، وإذا بقي تصنيف واحد يصبح أساسياً تلقائياً.
- product_materials لا يحل محل product_fabrics: الأول تركيب نسب، والثاني نوع قماش.
- مجموعات الوصف typed ليست product_attribute_values، ولا تُجمع في حقل JSON عام.

**حماية التغييرات:** تغيير الجنس/التصنيف بعد وجود مقاسات يتبع UI-02 (مقارنة الحالية والمقترحة واختيار المستخدم بلا حذف تلقائي). تغيير نوع المنتج يراعي L4 ويمنع التغيير بعد وجود متغيرات أو قيم خصائص؛ لا حذف لقيم غير متوافقة بصمت. لا تنشأ مقاسات/مجموعات مركزية أو تعريفات خصائص من CAT-02؛ تستخدم Routes المالكة وفق ADR-0004 مع تحديث lookups.

هذه إضافة توثيقية مبنية على docs/backend/DATA_MODEL.md وCAT-02 على فرع vscode؛ لا تعني إجراء تعديل على schema أو تحقق API حي.


## 13. قرارات التنفيذ المعتمدة بعد مراجعة التناقضات — 2026-12-02

- **0أ — QuickCreate مختلط حسب الحقل:** مباشر للمرجع البسيط، محرر متخصص للكيان المتشعب، مشتق/حسابي للقيم غير المرجعية، وRoute للميزة المالكة وفق ADR-0004.
- **2أ — تأجيل CAT-01 Products List data layer:** الخطوة 2 تقتصر على lookups وعقد QuickCreate/DI/Routes اللازمة لمحرر CAT-02. تؤجل Repository/Cubit/Widgets الخاصة بقائمة CAT-01 إلى ما بعد اكتمال الخطوة 3.
- **R9/X-01:** قرار المصفوفة مغلق؛ يبدأ بناء 5b بعد اعتماد المعاينة والألوان. لا انتظار لقرار مالك إضافي.
- **L3/B-57:** دمج B-57 هو هدف خطوة التحصين؛ B-42 لا يغطي كل أقسام CAT-02.
- **R8/D-02-19:** الإدخال اليدوي دائماً، HID أول وسيلة مسح إضافية اختيارية، والكاميرا خارج نطاق V1.
- مصفوفة الحقول الإلزامية مخرج إعداد ومراجعة من الفريق/Backend، وليست سؤالاً جديداً للمالك. تبقى النسبة «—» حتى تسليمها واعتمادها.


## ملحق تنفيذ 2026-12-10 — إضافة سريعة، تصنيف أساسي، ورمز الموديل

- **Quick-create:** عولج مسار AppQuickCreateLauncher لعرض أخطاء المحررات بدلاً من ابتلاعها، ومحرر الفئات يحمّل الشجرة عبر GetCategoriesUseCase عند عدم تزويده بها. منتقي الأب AppEntityPicker ويستبعد الفئة نفسها وأحفادها. حالة التحميل/الفشل/إعادة المحاولة جزء من CategoryFormState.
- **Primary category:** LocalLookupPickerField يعرض فقط عناصر التصنيف المختارة. تعيين أول تصنيف تلقائياً؛ حذف الأساسي من مجموعة متعددة يتركه فارغاً ويمنع الحفظ حتى الاختيار، بينما البقاء على عنصر واحد يعينه أساسياً.
- **Model code:** اقتراح غير حاجز عبر `suggest_product_model_code`; التخصيص النهائي في `create_product_draft` أو `save_product_definition` عبر عداد ذري لكل prefix. Prefix مشتق من `brands.slug` لأن المخطط لا يحتوي brand code؛ `GEN` عند عدم وجود ماركة؛ خمسة أرقام. الرمز اليدوي يحفظ كما هو، والفارغ يصبح NULL.
- **التحقق:** اختبار SQL transaction rollback مرّ، واختبار جلستين متوازيتين أعاد رقمين مختلفين؛ REST/JWT وFlutter CI لا يزالان بوابتي تحقق قبل الدمج.

## 10. مراجعة إصلاح الوصف والخصائص والمراجعة — 2026-12-10

### T6 — الخامات والأقمشة
- فصل واجهة «تركيب الخامات» عن «الأقمشة»: منتقي الخامات ثم بطاقات الخامات، ثم منتقي الأقمشة ثم بطاقات الأقمشة، ثم تعليمات العناية.
- بطاقة الخام تعرض الاسم والنسبة واختياراً واحداً للخامة الأساسية عبر Radio. عند اختيار خامة واحدة لأول مرة تُضبط نسبتها إلى 100% وتصبح أساسية تلقائياً؛ يبقى تحقق المجموع 100% قائماً.
- بطاقة القماش لا تعرض نسبة. دالة RPC نفسها لا ترفض تعدد `is_primary`، لكن الفحص الفعلي للمخطط وجد الفهرس الفريد الجزئي `ux_pf_one_primary` على `product_fabrics(product_id) WHERE is_primary`. لذلك عقد قاعدة البيانات يفرض قماشاً أساسياً واحداً؛ الواجهة تستخدم Radio واحداً ولا تسمح بتعدد الأساسي. يوجد القيد المناظر `ux_pm_one_primary` للخامات.
- `ProductDescriptiveSection.load()` يحتفظ بمستقبل تحميل واحد مشترك بين كتلي التصنيف والتركيب. تحميل منتقيات كل كتلة يجري بالتوازي، ثم تحميل العناصر المختارة المفقودة بالتوازي.

### T7 — الخصائص
- خيارات كل مجموعات `option_set_id` تُحمّل بطلب واحد باستخدام PostgREST `in.(...)` ثم توزع على المجموعات.
- محرر JSON يعرض JSON منسقاً، ويحلل النص عند الكتابة؛ النص غير الصحيح يبقى ظاهراً ولا يتحول إلى قيمة صالحة، ويمنع التحقق الحفظ. حمولة B-57 تحمل القيمة المحللة كقيمة JSON وليست كنص Dart.
- تغيير نوع المنتج يطلب تأكيداً بعد حساب عدد القيم التي لا تنتمي إلى النوع الهدف؛ الإلغاء لا يغيّر النوع. عند التأكيد، يصبح قسم الخصائص dirty حتى لو كانت حمولة النوع الجديد فارغة، ويرسل الاستبدال الكامل لحذف القيم القديمة ذرياً مع تغيير النوع. القفل يبقى للمتغيرات ومجموعات الخيارات.
- Migration `20261212213318` طبّقت `erp.product_attribute_value_guard` على مشروع الاختبار فقط؛ لا تعيد النسخة المرجعية تعريف `save_product_definition` لأن نسخة B-57 أحدث. تنظيف قيم الخصائص عند تغيير نوع المنتج غير مطبّق. أضيف D13 إلى ملف التشخيص للقراءة فقط.

### المتغيرات والمراجعة
- مراجعة تغييرات الألوان والمقاسات وجدت أن مزامنة معاينة المتغيرات كانت تحذف مسودات المتغيرات غير المحفوظة عند إزالة لون/مقاس. أصبح السلوك يحافظ على الصف ويعرض خطأ تحقق مترجماً حتى يصلح المستخدم الصف أو يحذفه صراحة؛ لا يوجد حذف صامت.
- نتيجة فحص المرحلة 4: لم أجد تصفيراً صامتاً لاختيارات الألوان أو المقاسات عند تغيّر النوع/الجنس؛ إزالة لون أو مقاس مستخدم في متغير محمية أصلاً في Cubit. التصفير الصامت المؤكد كان في مزامنة صفوف المتغيرات نفسها، وقد أزيل.
- T9 بقي مبنياً على الشاشة الحالية. أضيفت شارة «غير محفوظ» وقائمة بالأقسام المتغيرة مع روابط تنقل إلى مواقعها. يظل النشر/الأرشفة/الاستعادة معطلاً عند وجود تغييرات غير محفوظة.
- حارس المغادرة الحالي `ProductDetailsUnsavedChangesHandler` هو الآلية المعتمدة؛ لم تُنشأ آلية حراسة ثانية.

### حالة التحقق
- اختبارات الوصف والخصائص والمتغيرات عُدّلت/أضيفت في ملفاتها الحالية.
- Flutter format/analyze/test: لم تُشغّل لعدم توفر بيئة Flutter في جلسة العمل.
- Migration 04 للحماية مطبّقة على مشروع الاختبار بالإصدار `20261212213318`؛ تنظيف القيم عند تغيير نوع المنتج غير مطبّق. لم يُتحقق من REST/JWT أو سلوك التطبيق في مهمة المزامنة الحالية.
- لم تُلمس ملفات Core.


## CAT-02 UI cleanup — 2026-12-11

- بطاقة نوع المنتج تعتمد ترويسة ProductBlockFrame فقط؛ لا تكرر عنوان النوع ووصفه داخل جسم البطاقة.
- حالة الأصالة جزء من بطاقة الوصف بجوار عدّاد الأحرف، وتُحفظ عبر حقول B-57 الحالية دون تغيير أسماء المفاتيح أو القيم.
- التصنيفات (01.2) تبويب مستقل `classification`، ويُفتح مباشرة عبر `?tab=classification`. روابط أخطاء الفئات والجنس توجه إلى هذا التبويب دون anchor.
- بطاقة 01.4 للخامات، وبطاقة 01.9 لأنواع الأقمشة؛ تشتركان في قسم descriptive ومصدر المسودة نفسه، مع بناء منتقيات كل بطاقة من أنواع lookup التي تطلبها فقط.
- الخصائص المعروضة هي خصائص النوع مع الخصائص التي لها قيمة محفوظة للمنتج؛ بقية الخصائص الفعالة متاحة للإضافة اليدوية. الخاصية المطلوبة المرتبطة بالنوع لا تُزال. تبقى option sets المرتبطة بالنوع منفصلة عن قائمة الخصائص الإضافية.
- لا يُعدّل عقد B-57: `header`, `categories`, `genders`, `descriptive`, `attributes` وغيرها تبقى كما هي.
- لم تُشغّل Flutter format/analyze/test في بيئة العمل هذه؛ يلزم CI قبل اعتماد التنفيذ.


## CAT-02 follow-up — 2026-12-12

- تم تأكيد أن تحميل قسم descriptive محمي بـ Future مشتركة؛ استدعاء `load()` مرة أخرى بعد اكتماله لا يعيد طلب البيانات ولا يستبدل المسودة المحلية. أضيف اختبار انحدار لذلك.
- 01.4 تعرض الخامات ونسبها، و01.9 تعرض أنواع الأقمشة. لا تُضاف نسب للأقمشة لأن عقد B-57 الحالي لا يحتوي نسبة ضمن `descriptive.fabrics`؛ هذا القيد موثق في R70 ولا يُغيّر في تنظيف الواجهة.
- تبديل الباركود بين المصفوفة والقائمة موجود في `BarcodesBlockContent`، افتراضيه المصفوفة، وحالته محلية للواجهة. العرضان يقرآن ويعدلان `ProductBarcodesSection` نفسه، ولا تدخل حالة التبديل في payload.
- تدقيق التباعد الإضافي: بطاقات الألوان ومجموعات المقاسات والبطاقات المتعددة للباركود تستخدم فجوات من tokens، وحقول بطاقة المتغيرات متباعدة، وشبكات الصور تستخدم spacing/runSpacing.
- تحقق CI الأخضر على الفرع السابق SHA `0730343458b366e84c0e2b0f34bfab8f0c83edbc`. تغييرات هذا الفرع المتسلسل تحتاج دورة CI مستقلة قبل اعتبارها معتمدة.


## تحديث تنفيذ تبويب التسعير داخل CAT-02 — 2026-12-11

أُضيف `ProductDetailsTab.pricing` قبل `review` وسُجّل عبر `ProductBlockRegistry` ككتلة مستقلة. التبويب لا يشارك في `ProductDraftCoordinatorCubit` ولا في زر الحفظ العام؛ عمليات التسعير والتكلفة فورية، ثم يعاد تحميل بيانات المتغيرات.

- قائمة الأسعار الفعالة تُحمّل مع اختيار الافتراضية، وتظهر عملتها. تُقرأ بيانات العملة من `currencies`، ويُعرض سعر الصرف المعتمد من `exchange_rates` مقابل العملة الأساسية؛ غيابه يظهر `NO_RATE` وتنبيهاً منفصلاً.
- صفوف المتغيرات تعرض السعر الفعلي ومصدره، والقاعدة الفائزة، والسعر المجدول. يظهر «نسخ سعر الموديل» عندما يمكن استنتاج سعر يدوي مشترك من سعرين يدويين متطابقين على الأقل؛ لا يُخترع سعر موديل عند غموض القيم. يدعم التبويب تعميم السعر على الموديل أو التحديد والرجوع للتلقائي عبر `set_variants_price` و`clear_variants_price` فقط. نافذة السعر تعرض السعر بعد التقريب وفق منازل العملة وطريقة التقريب وزيادة التقريب (rounding increment). تحذير السعر دون التكلفة يعتمد التكلفة المحوّلة إلى عملة القائمة المستنتجة من الهامش الحالي.
- التكلفة لا تظهر إلا مع `costs.view`، وتحريرها يتطلب `costs.manage`. تدخل التكلفة بالعملة الأساسية حصراً؛ قبل التنفيذ تُستدعى `preview_cost_change`، ويظهر تأكيد عند وجود كمية مخزونية مع إجمالي فرق التقييم. السبب إلزامي، والقيمة أكبر من صفر.
- قراءة القوائم والعملات وأسعار الصرف تتم عبر عقود يملكها كتالوج المنتجات، وفتح محرر القواعد يتم عبر عقد Core يطبقه Feature التسعير. إنشاء قاعدة منتج يفتح المحرر الحالي مع تثبيت `productId` و`priceListId` وأولوية مقترحة `-2147483648`. بعد الحفظ يعاد التحميل وتُعرض نتيجة القاعدة الفائزة أو اسم القاعدة التي غلبتها. يعرض التبويب قائمة مختصرة بالقواعد الفائزة الفعلية المستنتجة من المتغيرات، ويعرض الفائز لكل متغير؛ لا يدّعي عرض كل القواعد المرشحة التي لم تفز.
- المنتج غير المحفوظ للقراءة فقط، والمنتج بلا متغيرات يعرض حالة فارغة ورابط تبويب المتغيرات. شاشة المراجعة تضيف تنبيهاً غير مانع عند اكتشاف متغيرات بلا سعر أو بلا تكلفة لمن يملك `costs.view`.

الاختبارات المضافة تغطي تحميل القائمة الافتراضية، عدم وجود قوائم، التعميم، الرجوع للتلقائي، تمييز `NO_RATE`، وحالات القراءة فقط والتنبيه في المراجعة. لا تدّعي هذه الاختبارات بعد تغطية كل نوافذ التأكيد/التكلفة/الأولوية؛ بوابة CI النهائية هي المرجع.

**افتراضات التنفيذ:** أولوية `-2147483648` مقترح قابل للتغيير من المحرر، ولا يوجد CHECK على عمود `priority` في قاعدة الاختبار وقت الفحص. تكلفة التعديل تُدخل بالعملة الأساسية لأن `preview_cost_change` يستقبل مبلغاً أساسياً بلا معامل عملة، بينما دالتي الحفظ تستقبلان العملة. لم تُعدّل قاعدة البيانات في هذه المهمة.


## إضافة تبويب التسعير حسب القواعد — 2026-12-11

- تبويب التسعير يعرض جدولاً متجاوباً للمتغيرات: المتغير (لون/مقاس/SKU)، السعر الفعلي ومصدره، سعر القاعدة، الفرق بين السعر اليدوي وسعر القاعدة، ثم متوسط التكلفة وآخر شراء وهامش الربح لمن يملك صلاحية التكلفة. يستخدم AppDataView آلية الجدول/البطاقات المتجاوبة والاختيار المدمجة، وتُعرض إجراءات الصف عبر AppRowActions.
- يعرض سعر القاعدة حتى مع وجود سعر يدوي، دون تغيير resolve_price أو أولوية البيع. حالات NO_RULE وNO_COST وNO_RATE ظاهرة صراحة. اسم القاعدة يبقى ظاهراً؛ نسبة القاعدة وأساس التكلفة والتكلفة الأساسية مخفية عن غير المصرح لهم.
- قسم القواعد المنطبقة يستند إلى get_product_applicable_rules ويعرض الترتيب والنطاق والطريقة والنسبة والأولوية وشارة الفائز. اقتراح الأولوية: أقل أولوية منطبقة ناقص واحد، مع حد -2147483648.
- استدعاء RPC السعر حسب القاعدة وقائمة القواعد بالتوازي مع get_product_pricing. فشل أي منهما يعرض تنبيهاً خفيفاً ولا يسقط بيانات التسعير الأساسية.
- نافذة أثر التكلفة لها عنوان ثابت موجز، والتفاصيل (الكمية وفرق التقييم) في نص التأكيد. جميع حقول النماذج Stateful وتدير controllers/dispose ذاتياً.
- Migration 11 مطبّقة على مشروع الاختبار بالإصدارين `20261212213351` و`20261212213411` بعد Migration 10. لم يُتحقق من REST/JWT أو سلوك التطبيق في مهمة المزامنة. لا تعديل على resolve_price أو دوال الكتابة أو منطق البيع.


## R8 — Core scan foundation and CAT-02 barcode input

- أُنشئ `ScanService` في `core/platform/scan/` عند أول مستهلك فعلي في CAT-02، اتساقاً مع قدرة المسح المشتركة المسماة في PLATFORM_STRATEGY P2 ومع قاعدة الاعتماديات P7. المحول الحالي keyboard-wedge فقط؛ لا يدّعي دعم كاميرا أو منصة فعلية.
- `AppScanInput` هو واجهة الاستخدام المشتركة: يرسل الإدخال عند Enter بعد تطبيع الأرقام العربية/الفارسية وإزالة محارف التحكم والاتجاه وبادئة AIM. يجب ضبط القارئ الفعلي لإرسال Enter. قد تتأثر رموز CODE128/CODE39 الحرفية بتخطيط لوحة مفاتيح عربي؛ لم يُختبر قارئ فعلي.
- بحث الباركود في CAT-02 يبقى عقداً خاصاً بالميزة وفق ADR-0004؛ عند ظهور مستهلك فعلي في فواتير البيع/الشراء، يُنشأ عقد Domain عام بقرار ADR مستقل بدلاً من استيراد Repository الكتالوج.
- البحث لا يغيّر `ProductBarcodesSection` ولا يوسّخ القسم. وضع الإضافة يتحقق من Check Digit قبل `addFactoryBarcode` حتى لا يفعّل `hasInvalidFactoryDraft` عند إدخال غير صالح.
- لم تُعدّل قاعدة البيانات أو الحفظ العام أو عقد B-57. ما لم يُختبر: قارئ HID فعلي، تخطيط عربي، لوحة أندرويد الافتراضية مع قارئ Bluetooth، كاميرا، ومحولات Android/Windows.


### تنفيذ R8 — طباعة ملصقات الباركود

أضيفت خدمة Core مستقلة `PrintService` مع مستندات ونتائج وقدرات الطباعة، ومحول HTML للويب وUnsupported fallback للمنصات غير المدعومة. في CAT-02 أضيف إنشاء مستند ملصقات للباركودات الأساسية المحفوظة، وحوار اختيار المتغيرات والنسخ، مع حدود 50 نسخة لكل ملصق و500 إجمالاً. زر الطباعة لا يغيّر الحفظ أو النشر، ويتعطل عند وجود تغييرات غير محفوظة في المتغيرات. يُستخدم اسم المنتج من `IdentityPreviewSlice` عند توفره. نافذة المتصفح والطابعات الفعلية لم تُختبر؛ لا يدّعي التنفيذ دعم PDF أو Android أو Windows أو الطابعات الحرارية.

---

## إعادة تنظيم قسم «وحدات البيع» (Sales Units Unified Tabs) — 2026-12-14

### 1. المشكلة والحل البنيوي المعتمد
- استبدال المستوى المزدوج السابق (`ProductDetailsSalesNavigation` بـ 3 تبويبات + شرائح فرعية داخل `ProductPricingOverviewSection`) بمستوى تبويبات واحد مباشرة تحت مرحلة `salesUnits` باستخدام `AppTabs`:
  **ملخص | المتغيرات | السعر | الباركود | الكمية**
- تبويب **المتغيرات** يستبدل عرض «البيانات» السابق ويدمج محرر المتغيرات.
- تُنقل كل ميزات تبويبي الباركود والتسعير المنفصلين قبل إزالة التبويبين القديمين (`block-03-2` و`block-04-9`).
- الروابط والتنقل القديم (ومنه مراحل المراجعة والنشر) يبقى موجهاً للتبويب الجديد الصحيح (`?tab=variants` ← المتغيرات، `?tab=details&section=barcodes` ← الباركود، `?tab=pricing` ← السعر، مع إمكانية تمرير `subTab`/`filter` عبر الحالة أو المعاملات).

### 2. بطاقة التحليل (Analysis Card)
- **المستخدمون والصلاحيات (فصل كامل، لا تُربط الشاشة كلها بصلاحية واحدة):**
  - `catalog.manage`: إدارة المتغيرات والباركود + قراءة الأسعار الفعالة (دون تكلفة أو تعديل سعر).
  - `pricing.manage`: تعديل الأسعار الفردي والجماعي، إنشاء/إسناد قواعد التسعير، تنبيهات السعر.
  - `costs.view`: رؤية أعمدة التكلفة والهامش وسجل تكلفة السوق، وفلاتر `تحت التكلفة`/`بلا تكلفة`.
  - `costs.manage`: تصحيح التكلفة وإضافة تكلفة السوق.
  - `inventory.view`: عرض كميات تبويب **الكمية** (عند غيابها تُعرض رسالة عدم كفاية الصلاحية داخل تبويب الكمية فقط).
  - **الملخص:** يعرض فقط البنود التي تسمح بها صلاحيات المستخدم الحالية.
- **حالة العرض المشتركة (`SalesUnitsViewController`):**
  - تدير حالة العرض فقط (التبويب النشط، البحث، الفلاتر العامة والخاصة، الترتيب، التحديد، إظهار/إخفاء الفلترة والترتيب والتحديد، ووضع العرض جدول/بطاقات/مصفوفة). **لا تنسخ البيانات ولا تدير الحفظ.**
  - البحث (لون، مقاس، SKU، باركود، اسم)، الفلاتر العامة (اللون، المقاس، الحالة)، التحديد، وحالة أزرار الإظهار/الإخفاء تبقى محفوظة عند تبديل التبويب.
  - الترتيب العام: اللون، المقاس (وفق `sort_order` للمقاسات)، SKU، الحالة.
  - عند إخفاء فلاترٍ لبعض الصفوف المحددة: يعرض شريط الإجراءات الجماعية `محدد {total} (منهم {hidden} مخفيين)`.
  - طرق العرض: جدول / بطاقات / مصفوفة (تظهر المصفوفة فقط عند وجود ألوان ومقاسات).
- **المسودات الجديدة:** تظهر في تبويب **المتغيرات** فقط؛ في **السعر** و**الباركود** و**الكمية** يظهر سطر تنبيه هادئ: «{count} متغيرات جديدة تظهر بعد الحفظ» دون عرض صفوف مقفلة.
- **تفاصيل وتعديل كل تبويب:**

| التبويب | الأعمدة | الفلاتر الخاصة | الترتيب الخاص | زر الإضافة الأساسي |
|---|---|---|---|---|
| **ملخص** | تقرير تفاعلي (كل سطر يفتح تبويبه والفلتر) | لا يوجد | لا يوجد | لا يوجد |
| **المتغيرات** | الاسم، SKU، الوحدة، الافتراضي، الحالة | مسودة/محفوظ، لون أو مقاس معطوب | المسودات أولاً | متغير جديد (`catalog.manage`) |
| **السعر** | السعر لكل قائمة (شارة للمصدر يدوي/مجدول فقط)، المصدر (للقائمة المختارة)، الهامش (للقائمة المختارة + `costs.view`)، التكلفة (`costs.view`) | القائمة، المصدر، بلا سعر، تحت التكلفة (`costs.view`)، بلا تكلفة (`costs.view`)، بلا سعر صرف | السعر، الهامش (`costs.view`)، التكلفة (`costs.view`) | إكمال الأسعار (عدد) (`pricing.manage`) |
| **الباركود** | الأساسي، النوع، المصدر، العدد | بلا باركود، مصنع/داخلي، الترميز | الناقص أولاً | إكمال الباركود (عدد) (`catalog.manage`) |
| **الكمية** | المتوفر (`inventory.view`) | نفد، متوفر | الأقل أولاً | لا يوجد (قراءة فقط) |

- **الزر المقسوم (Split Button):** يظهر في التبويبات الثلاثة (المتغيرات، السعر، الباركود) فقط. الأساسي حسب التبويب، وبجانبه قائمة تضم (حسب الصلاحية فقط): متغير جديد، سعر، مسح باركود المصنع، توليد باركود داخلي، تكلفة سوق.
- **الإجراءات الجماعية (تظهر فقط في تبويبها وبمعاينة الأثر حيث يلزم):**
  - المتغيرات: تفعيل (فوري في المسودة بلا حوار)، إيقاف (مع حوار معاينة الأثر).
  - السعر: تسعير (مع حوار معاينة الأثر)، العودة للتلقائي (مع حوار التأكيد).
  - الباركود: توليد باركود داخلي للمحدد (مع حوار معاينة الأثر)، طباعة ملصقات.
- **أدوات التسعير والتكلفة (الإعدادات النادرة):** قائمة منظمة تعيد استخدام الأقسام الحالية داخل حوارات: قواعد التسعير، سجل تكلفة السوق، تصحيح التكلفة، والعرض بالعملة الأساسية.
- **المصفوفة:**
  - المتغيرات: 4 حالات مرئية بوضوح (فارغة، جديدة غير محفوظة، فعالة، موقوفة) + منتقي الوحدة الافتراضية + زر تفاصيل صغير (بدون النقر المطول)؛ إزالة الصح عن متغير محفوظ توقفه ولا تحذفه.
  - السعر والباركود: تعرض وتعدل قيمة التبويب؛ الكمية: قراءة فقط.
- **تفاصيل وتعديل متغير واحد:**
  - اللابتوب (Desktop): `AppDetailsPanel` مكان عمود المعاينة، وإغلاقها يعيد المعاينة.
  - التابلت والهاتف (`!isDesktop`): `showAppFormDialog(..., sheetOnTablet: true)` كقائمة من الأسفل، مع حارس تأكيد التعديل غير المطبّق قبل الإغلاق أو الانتقال لمتغير آخر.
- **الحالات (Loading / Empty / Error / Permission Denied):** عبر `AppSkeleton` / `AppEmptyState` / `InlineBanner` + إعادة المحاولة، مع الحفاظ على التبويبات وشريط الأدوات مستقراً.

### 3. جدول ما يُحفظ فوراً وما ينتظر زر الحفظ العام (B-57)
| العملية | التوقيت | الجهة المالكة | ملاحظة للمستخدم |
|---|---|---|---|
| إنشاء/تعديل/تفعيل/إيقاف متغير | ينتظر زر الحفظ العام (B-57) | `VariantsSectionCubit` | نقطة `dirty` على تبويب المتغيرات + شريط الحفظ أسفل الشاشة |
| إضافة باركود مصنع / طلب توليد باركود داخلي / تعيين أساسي / إيقاف باركود | ينتظر زر الحفظ العام (B-57) | `ProductBarcodesSection` | نقطة `dirty` على تبويب الباركود + شريط الحفظ أسفل الشاشة |
| تعديل السعر / العودة للسعر التلقائي / حفظ أسعار المصفوفة | فوري على الخادم | `ProductPricingCubit` | يظهر تأكيد/نتيجة فورية ويعاد تحميل الأسعار |
| تصحيح التكلفة / إضافة تكلفة سوق | فوري على الخادم | `ProductPricingCubit` | يطلب معاينة فرق التقييم والسبب ويحفظ فوراً |
| إضافة/تعديل/ربط قواعد التسعير للمنتج | فوري على الخادم | `ProductPricingRulesSection` | يحفظ فوراً ويعيد تقييم القاعدة الفائزة |
| قراءة الكمية والملخص | قراءة فقط | `ProductPricingCubit` + الأقسام المحملة | لا تعديل مباشر |

### 4. مؤجل (خارج النطاق الحالي)
- أي تعديلات على قاعدة البيانات أو RPCs أو migrations.
- تحويل التعديلات الفورية للتسعير إلى مسودات أو بناء نظام حفظ موحد موازٍ لـ B-57.
- النقر المطول لفتح تفاصيل خلية المصفوفة على الويب (استُعيض عنه بزر تفاصيل صغير ظاهر).
- رسوم بيانية داخل تبويب الملخص.


## حالة تنفيذ إعادة تنظيم وحدات البيع — 2026-12-14

الفرع: `feat/cat02-sales-units-reorg`.

### ما تم توصيله في الكود

- `AppTabs` يعرض محتوى التبويب النشط فعلياً؛ التبويبات الخمسة مرتبطة بمواقع CAT-02 القديمة والجديدة.
- تبويب الملخص مسجل في DI، ويستخدم `SalesUnitsSummaryCalculator` مع فصل حالة «ناقص» عن «بلا سعر صرف»، وإظهار الأعداد كغير معروفة عند فشل مصادر البيانات.
- شريط الأدوات المشترك يعيد استخدام `FilterBar` ويعرض البحث والفلاتر العامة (اللون/المقاس/الحالة) والفلاتر الخاصة بالتبويب والشرائح النشطة القابلة للإزالة. حالة البحث والفلاتر والترتيب والتحديد محفوظة في `SalesUnitsViewController` عند الانتقال بين التبويبات.
- الترتيب العام (اللون/المقاس/SKU/الحالة) يطبق في المتغيرات والسعر والباركود والكمية، مع الترتيب الخاص لكل تبويب. الفلاتر العامة للون والمقاس والحالة تطبق في السعر والباركود والكمية والمتغيرات.
- التحديد المشترك موصول في المتغيرات والسعر والباركود والكمية. `BulkActionBar` يعرض عدد العناصر المحددة المخفية بفعل الفلاتر.
- `AppSplitButton` موصول في المتغيرات والسعر والباركود. الأساسي: متغير جديد / إكمال الأسعار (N) / إكمال الباركود (N)، والقائمة تعرض الإجراءات وفق الصلاحيات.
- الإجراءات الجماعية موصولة: تفعيل المتغيرات دون حوار، إيقافها بعد معاينة الأثر، تعديل الأسعار بعد معاينة، العودة للتلقائي بتأكيد، توليد الباركود الداخلي بعد معاينة، وطباعة بطاقات الأسعار للمحدد.
- توليد الباركود الداخلي للمحدد يتجاوز المتغيرات التي لديها باركود أساسي فعال؛ لا يستبدل باركود المصنع الموجود.
- تبويب الكمية للقراءة فقط، ويعرض مصفوفة لون × مقاس عبر `AppMatrixEditor` مع بقاء جدول/بطاقات البيانات، ويطبق فلاتر اللون/المقاس/الحالة/نفد/متوفر وترتيب الأقل أولاً.
- السعر يعرض عموداً مستقلاً لكل قائمة أسعار من `pricesByPriceList`، مع مصدر كل سعر؛ وتبقى أعمدة المصدر/الهامش/التكلفة للقائمة المختارة وفق `costs.view`. يطبق فلتر القائمة/المصدر/بلا سعر/تحت التكلفة/بلا تكلفة/بلا سعر صرف، وترتيب السعر/الهامش/التكلفة.
- الباركود يعرض الأساسي والنوع والمصدر وعدد الباركودات الفعالة لكل متغير، ويطبق فلاتر الوجود/المصدر/الترميز وترتيب الناقص أولاً.
- رسائل توقيت الحفظ موجودة في تبويبات المتغيرات والباركود (ينتظر الحفظ العام) والسعر (يحفظ فوراً). يظهر عدد المتغيرات الجديدة التي لن تظهر في السعر/الباركود/الكمية حتى الحفظ.
- `readOnly` يمنع إجراءات التعديل، وتظل الصلاحيات منفصلة بين `catalog.manage` و`pricing.manage` و`costs.view` و`costs.manage` و`inventory.view`.
- أُعيد ربط الإجراءات التاريخية من `ProductSalesUnitsBoard`: تفعيل/إيقاف المحدد، توليد داخلي دون استبدال الأساسي، طباعة بطاقات المحدد، فتح Composer التسعير، وإظهار بيانات الباركود. محرر المتغيرات يبقى متاحاً مع مسودات التعديل.

### ما لا يزال يحتاج إغلاقاً قبل اعتماد CAT-02

- جدول السعر أصبح يعرض عموداً لكل قائمة أسعار من العقد الحالي `pricesByPriceList`؛ يجب تأكيد صحة البيانات لكل قائمة واختلاف عملاتها بصرياً.
- اختبارات واجهة إضافية لازمة لمعاينات أثر الإجراءات الجماعية، تفعيل/إيقاف الصلاحيات، تشغيل كل عناصر SplitButton، التحديد عبر التبويبات الأربعة، واختبارات تباعد موجبة لكل Column/Row/Wrap المعدل.
- مصفوفة الكمية تجمع المحاور حسب أسماء اللون والمقاس المتاحة في عقد التسعير؛ يلزم التأكد من عدم وجود أسماء مكررة قبل اعتبارها مرجعاً فريداً للمحاور.
- يلزم اختبار تكاملي/بصري لمسح باركود المصنع المتتابع والطباعة من المتصفح وحارس الطباعة عند وجود مسودات.
- لم يُجر تحقق بصري شامل عند 360/600/900/1200 مع RTL/LTR والفاتح/الداكن. لا توجد بيئة تشغيل محلية؛ CI هو بوابة الاختبارات الآلية.
- لا يُعلن اكتمال المهمة أو جاهزية الدمج قبل نجاح CI gate على آخر SHA وإغلاق البنود أعلاه.

### تحديث الدمج والفلاتر — 2026-12-14
- دُمج `feat/cat02-su-b` في هذا الفرع بدمج ثنائي الأصل، commit `5c0576efc12ce946da536dc151436b73bfd33a9b` (PR #203).
- `feat/cat02-su-a` كان موجوداً بالكامل في تاريخ هذا الفرع مسبقاً؛ لا توجد commits إضافية لنقله.
- بعد الدمج حُذفت أغلفة السعر والباركود الفارغة وواجهة `sales_units_view_contracts.dart` القديمة. احتُفظ بتنفيذ تبويب الكمية الأحدث الموجود في فرع إعادة التنظيم.
- الفلاتر المشتركة أصبحت تُستهلك جزئياً في المحتوى: المتغيرات (بحث/لون/مقاس/حالة/مسودة/مرجع معطوب)، السعر (بحث/حالة/مصدر/مشكلة سعر/قائمة)، والباركود (بحث/لون/مقاس/حالة/وجود/مصدر/ترميز). الكمية تستهلك البحث والحالة والكمية.
- روابط المراجعة والملخص تضبط الفلتر قبل الانتقال، وتستهلكه التبويبات المستهدفة للفلاتر أعلاه.

### الحالة الحالية للفجوات والتحقق — 2026-12-14

- تم توصيل شريط الأدوات والفلاتر النشطة والترتيب المشترك والتحديد عبر التبويبات الأربعة ذات الصفوف، مع عداد المحدد المخفي.
- تم توصيل SplitButton وBulkActionBar ومعاينات الأثر وإجراءات التفعيل/الإيقاف والتسعير وتوليد الباركود والطباعة للمحدد.
- السعر والكمية يطبقان فلاتر اللون/المقاس من شرائح المعاينة المشتركة؛ الكمية تعرض مصفوفة قراءة فقط.
- ما زال عمود كل قائمة أسعار في الوقت نفسه غير منفذ؛ يعرض السعر القائمة المختارة فقط. وتبقى اختبارات التباعد الشاملة، اختبارات الصلاحيات/الإجراءات، والتحقق البصري اليدوي مفتوحة.
- أضيفت اختبارات `sales_units_price_filters_test` و`sales_units_quantity_filters_test` و`sales_units_barcode_filters_test` و`quantity_matrix_view_test` إلى جانب اختبارات الحالة والفلاتر القائمة.
- CI رقم #9641 نجح بالكامل على commit `a203186417d8396c00d6676a50b7f58d713e415f`، لكنه تحقق من إصلاح حد الأسطر فقط قبل توسعة بقية الميزات.
- التشغيل #9716 كشف ثلاثة تحذيرات Analyze (استيرادان غير مستخدمين واستيراد مكرر) على مراجعة أقدم، وأُصلحت في commits لاحقة. أُلغي تشغيله قبل إكمال الاختبارات.
- نتيجة CI على آخر SHA بعد هذه التعديلات والتوثيق لم تُثبت بعد؛ يجب اعتماد Analyze وShards 0–4 وCI gate على آخر commit.

### سجل التحقق بعد إصلاحات ربط التبويبات — 2026-12-14
- أُصلحت أخطاء Analyze التي كشفها التشغيل 49404662672: تمرير سياق التباعد محلياً في بناء التبويبات، واستيراد تعريف SalesUnitsTab في شريط الأدوات، واستيراد امتداد ترجمة AppKey في الفلاتر، وإزالة استيراد غير مستخدم.
- التشغيل 49414441930 أُلغي بسبب تحديثات متتابعة للفرع قبل اكتماله؛ لا يُحتسب نجاحاً ولا فشلاً للاختبارات.
- يجب اعتماد نتيجة تشغيل كامل على آخر SHA بعد توقف التعديلات، بما يشمل Analyze وShards 0–4 وCI gate.
- تبقى فجوات التسليم المدرجة أعلاه قائمة؛ لا يُعد هذا السجل إعلان اكتمال أو جاهزية دمج.
