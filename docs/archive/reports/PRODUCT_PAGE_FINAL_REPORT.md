# تقرير إغلاق صفحة المنتج — Final Stream

## بيانات التنفيذ
- الفرع: `feat/product-page-final`
- الأساس: `feat/product-page-completion`
- Base SHA: `31e382c3f216e496276b6e7c7416c5cf406bc423`
- Pull Request: [#127](https://github.com/AhmadKabawa/my_accounting_software/pull/127) — Draft، مفتوح وغير مدمج.
- آخر SHA قبل دفعة التنقل الحالية: `e58f7d1c9785915355f53b7e573c9635411a27fc`.

## ما تم تنفيذه أو تحديثه
| البند | الحالة | التفاصيل |
|---|---|---|
| Lookup kinds للمقاسات | DONE (تنفيذ الكود) | `sizeGroups` و`sizes` موجودان في `CatalogLookupKind` مع projections وcapabilities، واستخدام datasource العام. |
| Lookup tests/consistency | PARTIAL | اختبارات تغطية الأنواع موجودة؛ يلزم تأكيد نجاحها في CI بعد آخر commits. |
| Shared picker template | PARTIAL | مسار تفاصيل المنتج يستخدم shared picker field، واختبار الحارس يفحص الاستعمال المباشر؛ يلزم إثبات نجاح guard في CI. |
| Product type block | DONE (التسجيل) | مسجل في registry بالمعرّف `01.7` مع ربطه بحالة header. |
| Product tabs/navigation | PARTIAL — إصلاح قيد التنفيذ | أضيف مسار تنقل فرعي واضح بين Variants وBarcodes ضمن مرحلة المبيعات؛ صُححت مطابقة مجموعات التنقل للـanchors داخل أقسام الوصف والخصائص. يلزم اجتياز اختبارات CI. |
| SKU preview | FIX COMMITTED, CI PENDING | وُحّد مولّد SKU بين مساري variants/shared، وأصبح يستخدم `X` ثابتاً لكل جزء مفقود وفق قرار CAT-02؛ بقي التحقق من CI وربط القيم الفعلية لكل variant. |
| Quick-create permissions | FIX COMMITTED, CI PENDING | كل الأنواع، بما فيها color composer quick-add الخاص، تتحقق من `masterdata.manage`؛ يبقى `catalog.manage` شرطاً منفصلاً لتحرير المنتج نفسه. |
| Migration الوصف | NOT REQUIRED / NOT APPLIED | `docs/backend/DATA_MODEL.md` يعرّف `products.description` مسبقاً؛ ملف migration المضاف idempotent لكنه زائد عن الحاجة. لم يُطبّق، ويجب عدم تطبيقه كترحيل جديد ما لم يثبت اختلاف المخطط الحي. |
| CI regression: ProductBlockRegistry | FIX COMMITTED | كان الاختبار يتوقع 13 block بينما registry يسجل 14؛ أُضيف `01.7` إلى توقعات الاختبار. |
| CI regression: picker toolbar overflow | FIX COMMITTED, CI PENDING | جعل toolbar ينتقل إلى layout عمودي عند عرض نافذة أقل من 900px لتجنب overflow على عرض 768px. |
| CI regression: quick-add row remains visible | FIX COMMITTED, CI PENDING | أضيفت حالة تمنع إعادة إظهار اقتراح الإضافة بعد نجاح الإنشاء، وتُعاد عند إدخال استعلام جديد. |
| Picker guard path normalization | FIX COMMITTED, CI PENDING | تم توحيد فواصل المسارات باستخدام `Platform.pathSeparator` حتى يعمل guard على Windows أيضاً. |
| Barcode navigation | FIX COMMITTED, CI PENDING | أضيفت شريحة تنقل Variants/Barcodes لأن قسم الباركود كان ضمن مرحلة المبيعات دون مدخل تنقل ظاهر. |
| Barcode type/primary selection | FIX COMMITTED, CI PENDING | أضيف اختيار الأنواع المعتمدة، وتعيين أول باركود كأساسي مع إمكانية نقل primary داخل variant واحد. |
| Stage-group anchor resolution | FIX COMMITTED, CI PENDING | أصبح تحديد المجموعة يعتمد على anchor أولاً لتمييز الكتل المتقدمة داخل قسمي الوصف والخصائص. |

## إخفاقات CI التي جرى تحليلها
آخر تشغيل مكتمل قبل الإصلاحات: Flutter CI run `47998676105` على SHA `f81e399bfd551f48a25f1a9403b9b6c3cc7edd4e`.
- Analyze: PASS.
- Test shard 0/5: PASS.
- Test shards 1/5 و2/5 و3/5 و4/5: FAIL.
- Shard 1/5 و2/5 و3/5: `sizes_section_responsive_test.dart` كشف RenderFlex overflow بمقدار 6px عند عرض 768px (RTL/LTR).
- Shard 0/5: `quick_add_coordinator_test.dart` لم يجد زر الإضافة؛ سبب الاختبار أن AccessSnapshot منح `catalog.manage` بينما quick-create يتطلب `masterdata.manage`. صُحح fixture.
- Shard 3/5: `app_entity_picker_test.dart`، اختبار `quick add cancellation is inert and multi add preserves draft` وجد صف `Add entity: Created` بعد الإضافة؛ ما زال يحتاج إصلاحاً وتحققاً.
- Shard 4/5: `product_details_contracts_test.dart` كان يتوقع 13 block بينما الفعلي 14؛ صُحح التوقع بإضافة `01.7`.

## commits التي أُضيفت في جلسة الإكمال
- `84c73ad55bee86444423299df267693eef52ac13` — تحديث اختبار registry إلى 14 block.
- `50475f3544f1fd51e22eca2e8fa07ad2fc334b61` — تصحيح صلاحية quick-create في test fixture.
- `6cf16bd3e6dfe75fb130cde3e18ae1418f06318a` — إصلاح تخطيط toolbar في أحجام الشاشات اللوحية.

## إخفاقات CI الأخيرة والإصلاحات
- تشغيل SHA `8598f72`: Analyze وShards 1/5 و2/5 و4/5 نجحت؛ Shard 3/5 كشف بقاء صف quick-add بعد الإضافة، وShard 0/5 كشف خرق حدود imports بين shell وbarcode/variants.
- عُدّلت ملكية إخفاء quick-add query إلى `AppEntityPicker` parent عبر `ValueNotifier` حتى تبقى بعد تحديث parent options، مع اختبار ظهور اقتراح جديد لاستعلام مختلف. وأصبحت تسميات تنقل Variants/Barcodes تأتي من shell localization بدلاً من استيراد مفاتيح owners الشقيقة.
- إصلاحات overflow على عرض 768px وملفات UI الطويلة وfixtures صلاحيات Master Data نجحت في Shards 1/5 و2/5 و4/5 في ذلك التشغيل.

## ترتيب العمل المتبقي
1. انتظار اكتمال CI على آخر commit من دفعة التنقل والإصلاحات، ثم معالجة أي shard failures جديدة من logs.
2. تأكيد اختبارات architecture: lookup kind consistency وpicker template guard، والتحقق من عدم وجود أي استخدام مباشر خارج shared template.
3. استكمال تدقيق Barcode block مقابل CAT-02 وB-57؛ أضيف اختيار أنواع المصنع المعتمدة. ما زال مسح الباركود لفتح المتغير وطباعة الملصقات غير منفذين، ويلزم حسمهما/تنفيذهما قبل إعلان CAT-02 كاملة.
4. مراجعة migration الوصف مقابل schema التاريخي؛ تبقى migration ملفاً غير مطبق، وتحذف/تعدل إذا ثبت أن العمود موجود مسبقاً.
5. تدقيق Responsive على 390/768/1366 وLTR/RTL وLight/Dark، خصوصاً المقاسات والاختيار المتعدد.
6. تحديث التقرير بالأدلة النهائية، ثم إبقاء PR Draft حتى CI أخضر ومراجعة البنود.

## دفعة إصلاحات إضافية
- `0b9c685` — إخفاء اقتراح quick-add بعد نجاح الإنشاء، مع إظهاره مجدداً عند بدء استعلام جديد.
- `e58f7d1` — إصلاح تطبيع مسارات guard عبر الأنظمة.
- `86af6dc` — إتاحة الوصول إلى Barcodes من شريط مرحلة المبيعات، وتصحيح مجموعات navigation حسب anchors، وتحديث الاختبارات.
- دفعة الباركود الحالية — إضافة اختيار نوع باركود المصنع واختبار حفظ النوع.
- دفعة SKU الحالية — توحيد المولد وإلزام fallback ثابت `X-X-X` للأجزاء المفقودة.
- دفعة الصلاحيات الحالية — منع quick-create للون المرجعي ما لم تتوفر `masterdata.manage`، مع إبقاء صلاحية تعديل المنتج منفصلة.
- دفعة CI الأخيرة — نقل مفاتيح شريط Variants/Barcodes إلى shell localization، وجعل منع تكرار quick-add query محفوظاً في حالة picker الأم.
- دفعة الباركود الإضافية — دعم تعيين باركود أساسي واحد لكل متغير من الواجهة.
- دفعة التنقل الحالية: إضافة شريط Variants/Barcodes، تصحيح تعيين مجموعات anchors، وتحديث اختبارات ترتيب المجموعات والتبويبات؛ يجري إرسالها في commit مستقل.

## حدود التحقق
- لم تُنفذ أي migration على Supabase.
- لا يُدّعى نجاح Flutter tests محلياً؛ مصدر نتائج الاختبارات هنا هو GitHub Actions.
- لا يُعلن اكتمال المهمة أو جاهزية الدمج قبل CI أخضر وإغلاق البنود المتبقية أعلاه.


## تحديث المرحلة الأولى — تشخيص وإصلاح صف quick-add

- الفرع: `feat/product-page-final`، PR #127 ما زال Draft ومفتوحاً وغير مدمج.
- التشخيص السابق على SHA `6c2fe6999f73a0a7aa973f017c346000b27ef261` (Flutter CI run [48157890297](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/48157890297)، shard 3): فشل النقر على صف الإضافة السريعة.
- رسالة Flutter الحرفية: `Warning: A call to tap() with finder "Found 1 widget with text "Add entity: Created": [Text("Add entity: Created", ...)]" derived an Offset (Offset(329.0, 348.6)) that would not hit test on the specified widget.`
- تفاصيل hit-test الحرفية: `HitTestResult(_RenderInkFeatures#bb593@Offset(316.0, 275.1), RenderCustomPaint#effc7@Offset(316.0, 275.1), RenderPhysicalShape#2fd93@Offset(316.0, 275.1), RenderTapRegion#389be@Offset(316.0, 275.1), RenderStack#d3706@Offset(329.0, 348.6), _RenderLayoutBuilder#9d873@Offset(329.0, 348.6), _RenderDeferredLayoutBox#721fa@Offset(329.0, 348.6), _RenderTheater#f0759@Offset(329.0, 348.6), RenderAbsorbPointer#57c18@Offset(329.0, 348.6), RenderPointerListener#7655a@Offset(329.0, 348.6), RenderSemanticsAnnotations#77836@Offset(329.0, 348.6), ...)`.
- نتيجة التأكيد الحرفية: `Expected: no matching candidates` ثم `Actual: _TextWidgetFinder:<Found 1 widget with text "Add entity: Created">`.
- Analyze وshards 0 و1 و2 و4 نجحت في ذلك التشغيل؛ shard 3 وCI gate فشلا. الاختبار المستهدف كان SKIPPED لأن التشغيل كان push وليس workflow_dispatch.
- أضيفت تأكيدات هندسية وhit-test قبل النقر، وأصبح صف quick-add خارج ListView ومثبتاً أعلى قائمة النتائج. ارتفاعه محسوب كصف مستقل في preferredHeight، مع إبقاء dismissedQuickAddQuery وresetRemoteSearch دون تغيير.
- أضيفت تغطية responsive بعروض 390/900/1366، single/multi، no-results/multiple-matches، والتحقق من بقاء Done قابلاً للتفاعل في multi. أضيف أيضاً اختبار تمرير قائمة طويلة يؤكد أن صف quick-add يبقى واحداً وثابت الموضع.
- عُدّل Flutter CI ليصدر annotations وملخصاً بأسماء الاختبارات الفاشلة لكل shard، مع توحيد concurrency على اسم الفرع.
- **حالة التحقق:** لم يُشغّل workflow_dispatch بهذه الأدوات؛ لا يُعلن نجاح الاختبارات أو CI حتى ظهور نتائج Actions على SHA الجديد. تشغيل push الكامل سيُستخدم للتحقق من Analyze والشظايا الخمس وCI gate.


## CI follow-up — 2026-12-08 (SHA `e8c8a387ea2440f9d142002e04df09d30ef8a2d1`)

- GitHub Actions run [48171308883](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/48171308883): `Analyze` succeeded; shards 1, 2, and 4 succeeded; shards 0 and 3 failed; `CI gate` failed. `Targeted test` was skipped.
- Shard 3 failure: `quick-add row stays pinned and hit-testable across responsive layouts` at `app_entity_picker_test.dart:1449`. Exact assertion: `Expected: a value greater than <44.0>; Actual: <44.0>`. The check required a strictly taller list although the acceptance requirement is a list height at least as tall as the medium quick-add row. Updated the assertion to inclusive comparison; no behavior assertion was removed.
- Shard 0 failure: `query reset retains active filters and sort` reported `A RenderFlex overflowed by 20 pixels on the bottom.` It occurs with the filter section expanded. The panel's preferred-height estimate counted one large row per filter, but the rendered filter section also contains its chip row and spacing. Increased the per-filter estimate to include a medium row and tokenized spacing, so the overlay reserves room for the actual filter controls.
- These are CI-log-backed diagnoses and code changes; this report does not claim the new commit or subsequent CI has passed. Runtime/Chrome and targeted workflow-dispatch remain unverified.


## تنفيذ فرع `feat/product-page-remaining` — جرد الملكية الحالية

- الفرع الجديد أُنشئ من `vscode` عند Base SHA `8e1846bf53cc0afb036647ae66432007b4f52bab`.
- لا دمج تلقائي؛ الهدف Draft PR إلى `vscode`.
- فُحص `feat/picker-generalization`: متقدم 24 commit عن `vscode`، وتغييره يتضمن ملفات shared picker وlookup وattributes المحظورة. لم يُدمج ولم تُنسخ ملفاته إلى هذا الفرع.
- مراجع العمل المقروءة: `AGENTS.md`، `docs/architecture/ARCHITECTURE_RULES.md`، `docs/architecture/KNOWN_PITFALLS.md`، `docs/design/SCREEN_BUILD_PLAYBOOK.md`، هذا التقرير، `CAT-02_UI_CONTRACTS.md`، `CAT-02_step2_field_coverage.md`، و`docs/backend/DATA_MODEL.md`.

### 1) جرد ProductBlockRegistry على Base SHA

| ID | Block | الحالة الفعلية | الدليل/النقص |
|---|---|---|---|
| 01.1 | BasicInfoBlock | مكتملة وظيفياً | مرتبطة بـ ProductHeaderSection وتعرض/تعدل بيانات الرأس. |
| 01.2 | CatalogPlacementBlock | مكتملة وظيفياً | كتلة اختيار التصنيفات/الجنس وربطها بقسم categories. |
| 01.6 | AdvancedSettingsBlock | جزئية | مسجلة وتستخدم حالة الرأس؛ تحتاج مراجعة الحقول/التغطية مقابل العقد قبل اعتبارها مكتملة بالكامل. |
| 01.3 | ProductDescriptionBlock | جزئية | محرر وصف حقيقي مع تحميل/تحديث/حفظ عبر header، حد 2000 حرف، عداد، وحالة تحميل/فشل؛ ليس Placeholder. |
| 01.4 | MaterialsCompositionBlock | placeholder | يعيد `ProductDetailsPlaceholder`؛ خارج ملكية هذا الفرع وممنوع تعديله. |
| 01.5 | TypeAttributesBlock | جزئية | كتلة مسجلة وتملك واجهة attributes؛ التنفيذ والربط التفصيلي خارج نطاق الملكية الحالية. |
| 01.7 | ProductTypeBlock | مكتملة وظيفياً | اختيار نوع المنتج متصل بحالة الرأس مع selectedId/selectedName/typeLocked/onChanged. |
| 02.1 | ColorPaletteBlock | مكتملة وظيفياً | تحميل وعرض وتعديل/تكرار/إزالة ألوان المنتج مع منع الإزالة عند الاستخدام. |
| 02.2 | AddColorBlock | مكتملة وظيفياً | يفتح Composer للإضافة السريعة ضمن صلاحية إدارة البيانات. |
| 02.3 | SizesSelectionBlock | جزئية | كتلة اختيار مرتبطة بالـlookups والاقتراحات؛ لا يعاد تدقيقها أو تعديلها ضمن ملكية هذا الفرع. |
| 03.1 | VariantsBlock | جزئية | يعرض SKU واحداً مبنياً من أول لون/مقاس مشتركين؛ لا توجد في owner الحالي قائمة/مصفوفة متغيرات فعلية لتوليد SKU مستقل لكل variant. |
| 03.2 | BarcodesBlock | جزئية | إدارة باركودات المصنع/الداخلية ونوعها والأساسي والإيقاف عبر B-57؛ لا يوجد مسح أو طباعة ملصقات. |
| 04.1 | ImagesBlock | placeholder | يعيد `ProductDetailsPlaceholder`؛ لا رفع أو إدارة صور ضمن هذه الكتلة حالياً. |
| 05.1 | ReviewBlock | placeholder | يعيد `ProductDetailsPlaceholder`؛ لا مراجعة تجميعية أو تحقق نشر في هذه الكتلة حالياً. |

ملاحظة: العدد الفعلي 14 كتلة. هذا الجرد يصف الكود على Base SHA ولا يعلن نجاح CI أو اكتمال CAT-02.

### قرار SKU قبل التنفيذ

- مولد SKU الحالي يطبع `modelCode-colorCode-sizeCode` ويستخدم `X` لكل جزء فارغ.
- واجهة Variants الحالية تستخرج `colors.first` و`sizes.first`؛ لذلك ليست بيانات كل variant، كما أن عقد ColorsPreviewSlice لا يضمن حقلاً باسم `code` للمكوّن.
- عقد CAT-02 يذكر أن P7 يملك VariantsPreviewSlice، لكن التنفيذ الحالي لا يحتوي محرر/مصفوفة variants تنتج هذه القيم. لا يجوز اختلاق توليفات أو توسيع shared contract الممنوع في هذا الفرع. يُسجل ربط SKU الفعلي لكل variant كـ PARTIAL مع طلب عقد/مصدر variant-specific من مالك P7/المسار المشترك.

### قرار الباركود

- الموجود: إضافة باركود مصنع، طلب توليد داخلي ضمن B-57، اختيار barcode_type، primary واحد لكل variant، تعطيل/تفعيل عبر الحالة، ومنع التكرار محلياً.
- مسح الباركود لفتح variant وطباعة الملصقات غير منفذين. لا تظهر أزرار أو مدخلات scan/print في BarcodesBlock أو BarcodeVariantCard على Base SHA؛ لذلك لا يوجد مسار شكلي لإزالته. تُؤجل الميزتان صراحةً ولا تُعلن ضمن V1 المنفذ في هذه الكتلة.

### Migration الوصف

- `docs/backend/DATA_MODEL.md` يعرّف مسبقاً `products.description` كعمود `text` في جدول products.
- migration `supabase/migrations/20261208000000_cat02_product_description.sql` زائد عن الحاجة وفق المستند الحالي؛ لم يُطبق على Supabase. سيُحذف من هذا الفرع في commit مستقل، ولا تُنشأ migration بديلة.

### حدود التنفيذ والتحقق

- لا تُعدّل الملفات المشتركة أو owners المحظورة المذكورة في المهمة.
- لم تُشغّل Flutter محلياً عبر GitHub connector؛ لا توجد ادعاءات format/analyze/test محلية.
- Chrome/runtime = `NOT_VERIFIED_RUNTIME` حتى تشغيل فعلي.
- لا يُعلن أي بند DONE قبل نجاح CI على SHA النهائي؛ يجب إضافة رابط Actions ونتيجة كل shard عند توفرها.


## 3) Barcode scan / label print — قرار التأجيل

- مراجعة `BarcodesBlock` و`BarcodeVariantCard` و`ProductBarcodesSection` واختبارات القسم لم تكشف أي زر أو حقل أو callback لمسح الباركود أو طباعة الملصقات.
- بحث المستودع عن scanner/scan/print label لم يُظهر مسار تنفيذ لهذه الميزات. لا توجد واجهة شكلية توحي بأنها متاحة كي نتركها ظاهرة.
- القرار: **PARTIAL / مؤجل**. لا نضيف APIs للكاميرا أو الطباعة في هذه المهمة؛ التنفيذ يحتاج متطلبات UX وصلاحيات منفصلة، وعزل المنصة خلف abstraction في Core/Platform مع اختبارات platform isolation. لا تُعلن ميزة scan-to-open-variant أو label printing على أنها منفذة.
- ما يبقى فعلياً: إدارة باركودات المصنع/الداخلية ونوع الترميز والأساسي والتعطيل عبر مسار حفظ B-57، كما هو موصوف في §1.


## Final execution update — `feat/product-page-remaining`

### Result by requested task

| المهمة | الحالة الحالية | النتيجة |
|---|---|---|
| 1. جرد ProductBlockRegistry | PARTIAL pending CI | أُضيف جدول الجرد أعلاه لـ14 كتلة مع تمييز placeholders والكتل الجزئية. |
| 2. SKU per variant | PARTIAL | أضيفت اختبارات لمدخلات variant مستقلة، التكرار الحتمي، وتغيير جزء واحد. لم يُربط العرض بعد بقيم كل variant فعلية: لا يوجد حالياً producer لمصفوفة variants أو VariantsPreviewSlice في owner؛ واجهة SKU تقرأ أول لون وأول مقاس مشتركين. يتطلب الإغلاق مصدر variant-specific من تنفيذ P7/عقده، ولا يجوز اختراع قيم أو تعديل shared contracts المحظورة. |
| 3. Barcode scan / label print | PARTIAL / deferred | لا توجد أزرار أو مدخلات scan/print في الكود الحالي؛ وثّقنا التأجيل بدلاً من إبقاء مسار شكلي. إدارة باركودات المصنع/الداخلية الحالية مستمرة عبر B-57. |
| 4. Description migration | PARTIAL pending CI | ثبت من DATA_MODEL أن `products.description` معرف مسبقاً كـtext؛ حُذف migration الزائد من هذا الفرع. لم يُطبق أي migration على Supabase. |
| 5. Responsive 390/768/1366 | PARTIAL | استبدلنا قيد 45% من عرض الشاشة في BarcodeVariantCard بقيد يعتمد على عرض الأب عبر LayoutBuilder، وأضفنا matrix test للباركود والوصف (390/768/1366 × RTL/LTR × Light/Dark). عُدّل shell matrix إلى العروض المطلوبة؛ wizard لديه matrix test موجود بالفعل بهذه العروض والاتجاهين والثيمين. ما زال يلزم تشغيل CI ومراجعة runtime، كما لا توجد تغطية matrix لكل من variants/preview/images/review. |
| 6. التقرير النهائي | PARTIAL pending CI | تم تحديث هذا التقرير بنتائج الجرد والقرارات والقيود وروابط التحقق المتاحة. |

### Commits على هذا الفرع

- `e3b6452bf463cb26c33cd4211b17f6da2ad0b911` — جرد ProductBlockRegistry وتحديث التقرير.
- `69a934d12fc97b46e59a6114af0c743e58fbf70` — حذف migration الوصف المكرر (لم يُطبق على Supabase).
- `8ad254465a3bc80faa8102127ca41ca1c5662df3` — اختبارات حدود مولد SKU.
- `0a7ac8cb5dda983205967fd43a89aebed6c1ad60` — تقييد عرض نص الباركود بعرض الحاوية الفعلي.
- `483b41f1422c77db2874a16c83a41757d982f357` — اختبار Responsive لبطاقة الباركود.
- `aa8fd857fc15453e37169e14c0b1838369d75dae` — توحيد عروض shell matrix إلى 390/768/1366.
- `4937bc7b0938f24d7c527a2a5a13e3d6d0a65e60` — اختبار Responsive لمحرر الوصف.
- `e8f8ad9d4c9feac4ad59b3504a9dda24215af074` — توثيق تأجيل المسح والطباعة.

### Scope / verification

- مقارنة `vscode...feat/product-page-remaining` أظهرت تعديلات في التقرير، BarcodeVariantCard، اختبارات barcode/description/shell/SKU، وحذف migration فقط. لم تتغير أي ملفات في shared picker أو shared presentation أو attributes أو sizes أو lookup owners.
- Base SHA: `8e1846bf53cc0afb036647ae66432007b4f52bab`.
- آخر SHA موثق قبل هذا التحديث: `e8f8ad9d4c9feac4ad59b3504a9dda24215af074`.
- GitHub Actions على SHA السابق: Flutter CI run [48195865390](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/48195865390) كان `pending` عند آخر قراءة؛ لا توجد نتيجة نجاح يمكن إعلانها بعد.
- Flutter local format/analyze/test: `NOT_VERIFIED` (لم تُشغّل محلياً).
- Chrome/browser runtime: `NOT_VERIFIED_RUNTIME`.
- Supabase migrations: `NOT_APPLIED`.
- لا يُعلن أي بند DONE قبل ظهور CI أخضر على SHA المقابل؛ سيبقى PR Draft إلى حين إغلاق المتبقي ومراجعة النتائج.


## PR / CI hand-off — 2026-12-09

- Draft PR: [#132](https://github.com/AhmadKabawa/my_accounting_software/pull/132), base `vscode`, head `feat/product-page-remaining`; لم يُدمج.
- Head SHA عند فتح PR: `99a6b6bda3f99d6d7b18bda403a85229e9246790`.
- Pull-request Flutter CI run [48196026197](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/48196026197) بدأ على SHA أعلاه؛ كانت الوظائف Analyze وshards 0–4 قيد التشغيل وآخر حالة مرصودة `in_progress`. تشغيل push على SHA نفسه أُلغي بسبب concurrency بعد بدء تشغيل PR؛ لا يُعد الإلغاء نجاحاً ولا فشلاً للاختبارات.
- سيُعاد تشغيل CI تلقائياً على commit هذا التحديث الوثائقي. الحالة النهائية لهذا الفرع تبقى PARTIAL حتى تتوفر نتيجة CI خضراء على أحدث SHA، وتُراجع أي إخفاقات قبل تعديل الحالة.


## CI verification update — green on SHA `9777a73ba244cf94f4be1e5ccf029a27382c7d7a`

GitHub Actions run [48196178084](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/48196178084) completed successfully on the exact head SHA above:
- Analyze: PASS
- Full tests shard 0/5: PASS
- Full tests shard 1/5: PASS
- Full tests shard 2/5: PASS
- Full tests shard 3/5: PASS
- Full tests shard 4/5: PASS
- CI gate: PASS
- Targeted test: SKIPPED (the full sharded suite ran; no claim is made for the separate workflow-dispatch target).

This green result supersedes the earlier pending/in-progress CI notes for this SHA. It verifies the current code and tests in CI, but does not close functional gaps that are explicitly listed below.

### Reconfirmed P7 / SKU blocker against the approved contract

- `docs/implementation/CAT-02_UI_CONTRACTS.md` states that P7 owns and must define `VariantsPreviewSlice` before P8/P12/P13/P14 consume it; the slice shape is explicitly “to be defined by P7 before implementation”.
- The current `VariantsBlock` is only a generated/manual SKU preview. It reads `colors.first` and `sizes.first`, not a list of persisted or drafted variants.
- The current color extractor reads `component['code']`, but the approved P5 ColorsPreviewSlice contract does not include a `code` field for color components. The current color SKU component can therefore be empty and fall back to `X`; inventing a code from a name/ID would violate the contract.
- The approved CAT-02 product-details spec says the SKU is per variant and is editable per row; the variants table is a distinct workflow (T4/N2) and variant combinations are generated/selected before SKU assignment. It also says the matrix is not a prerequisite for the generator, but that does not create actual variant rows by itself.
- Therefore SKU's pure generator and X-per-missing-part rule are tested and CI-green, but per-variant UI binding is still **PARTIAL / blocked by P7 source contract and producer**. Do not mark the per-variant requirement DONE or fabricate rows from first selections/cartesian combinations in this branch.
- Required handoff to P7/shared-contract owner: define the immutable `VariantsPreviewSlice` row schema and publish each real variant's identity, product-color link/temp ID, size ID, variant name, and SKU draft/override state; define the color token source explicitly (the existing P5 contract does not expose a color code). Once that contract exists, bind SKU generation independently per variant and add widget tests for variant changes/removal/manual override.

### Current state after CI
- Registry audit: DONE (documented; code unchanged).
- Duplicate description migration removal: DONE (file removed from this branch; never applied to Supabase).
- SKU generator fallback and pure boundary tests: DONE; SKU per-real-variant UI integration: PARTIAL.
- Barcode scan-to-open-variant and browser label printing: PARTIAL / explicitly deferred; existing spec requires these as later V1 deliveries, so this is not CAT-02 complete.
- Barcode and description responsive fixes/tests: DONE for the owned widgets covered by the new matrix tests.
- Shell responsive matrix: updated to 390/768/1366; CI-green.
- Full responsive review of every owned block and Chrome/browser runtime: NOT_VERIFIED_RUNTIME / PARTIAL.
- Local Flutter commands: NOT_VERIFIED (CI is the evidence).
- No Supabase migration was applied.
- Draft PR #132 remains open against `vscode`; no automatic merge.

## CI verification update — green on SHA `37473d5c48e013b8e39e6e516ca204ca96a5469d`

GitHub Actions PR run [48197394264](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/48197394264) completed successfully on the exact head SHA above:
- Analyze: PASS.
- Full tests shards 0/5, 1/5, 2/5, 3/5, and 4/5: PASS.
- CI gate: PASS.
- Targeted test: SKIPPED by workflow configuration; the full sharded suite completed successfully.

### Latest responsive coverage added before this run
- Added a widget-test matrix for the owned ImagesBlock and ReviewBlock placeholder states at widths 390, 768, and 1366, in both LTR/RTL and Light/Dark.
- This supplements the owned barcode and ProductDescriptionBlock responsive matrices and the shell width-matrix update.
- The run above validates these tests on SHA `37473d5c48e013b8e39e6e516ca204ca96a5469d`; it does not establish Chrome/browser runtime verification.

### Status and remaining boundaries
- CI for SHA `37473d5c48e013b8e39e6e516ca204ca96a5469d`: GREEN (Analyze + all five full-test shards + CI gate).
- SKU generator fallback and pure boundary tests: DONE; binding the SKU independently to each real variant remains PARTIAL and blocked on the P7 `VariantsPreviewSlice` producer/schema and an explicit color-code source.
- Barcode scanning to open a variant and label printing: deferred / PARTIAL; no placeholder controls are claimed as implemented.
- Responsive matrices cover the owned barcode, description, ImagesBlock/ReviewBlock placeholder, and shell cases listed in this report; full responsive review of every owned block remains PARTIAL.
- Local Flutter commands: NOT_VERIFIED. Chrome/browser runtime: NOT_VERIFIED_RUNTIME.
- Supabase migrations: NOT_APPLIED.
- PR #132 remains Draft and open against `vscode`; no merge was performed.


## P9 descriptive classification/materials follow-up — `feat/product-classification-materials`

This addendum supersedes the 01.4 placeholder status in the historical base-SHA inventory above for the new working branch only.

| ID | Block | Current branch state | Notes |
|---|---|---|---|
| 01.3 | ProductDescriptionBlock | preserved | Not modified by P9. |
| 01.4 | MaterialsCompositionBlock | PARTIAL | Replaced placeholder with material/fabric/care lookup editor and B-57 descriptive section. CI pending. |
| 01.8 | DescriptiveClassificationBlock | PARTIAL | Newly registered independent block for age groups, seasons, collections, sports and tags. Added because 01.3 is already occupied by ProductDescriptionBlock; no existing block was displaced. CI pending. |

The historical inventory remains 14 entries at its recorded base SHA. The current registry adds 01.8 and therefore has 15 registered entries. Both 01.4 and 01.8 share one lazily-created `ProductSectionKey.descriptive` section and one B-57 payload; 01.3 remains its separate header description editor.

See `docs/archive/reports/PRODUCT_CLASSIFICATION_MATERIALS_REPORT.md` for the relation-table audit, B-57 mapping, material-percentage decision, permission split, tests, CI status and the out-of-scope reference-color initial-name request. No migration was added or applied. No code in shared, barcode, SKU, variants, images, publish, preview, or lookup owners was changed.


## P7 — product variants implementation hand-off

### Branch and phase commits
- Branch: feat/product-variants-p7, based on vscode; Draft PR #137.
- Phase 1 was committed and pushed before implementation so dependent owners can consume the contracts: 6acf0caa082ed93e2827f4c9bdea08292eabb22f.
- Implementation head: see the current PR #137 head SHA; this report is maintained in the same PR.
- No migration, SQL, Supabase schema, descriptive, images, preview, publish, barcodes, or picker-owner files were changed.

### P7 result by requirement

| Requirement | Status | Evidence / limitation |
|---|---|---|
| Immutable VariantsPreviewSlice row shape | DONE | P7 contract documents id/temp_id, product_color_id, product_color_temp_id, size_id, variant_name, sku, is_sku_manual, is_active, is_default. Shared constructor freezes the list and each row map; contract test covers defensive immutability. |
| StepStatusSlice source | DONE | Optional nullable source preserves old constructors; P7 publishes step 5 with source p7. Shared tests cover omitted and supplied source. P9/P10/P11 must set their own stable sources. |
| Read latest P4/P5/P6 slices | DONE | Variants section consumes ProductPreviewSnapshotStore latest Identity/Colors/Sizes slices and their subsequent updates. New rows are explicit color/size selections only; no Cartesian combinations are synthesized. |
| Per-row SKU and manual override | PARTIAL | Every new row uses the current ProductSkuGenerator and its X fallback for missing color/size tokens. Manual override is held in the draft and preserved through dimension changes. B-57 has no persisted is_sku_manual column/key, so a reloaded row is conservatively treated as manual to avoid overwriting its saved SKU. |
| Color code source | PARTIAL / owner decision required | P5's approved ColorsPreviewSlice component contract has no code key. Current runtime component maps may include colors.code, but COLORS_GENERATED_CODE_REQUEST confirms it is currently client-generated/editable and proposes a future server-generated code; it does not define a composite-color aggregation rule. P7 therefore does not consume it and keeps X for the color token. No name/ID derivation is used. |
| Protect used variants | PARTIAL / backend contract request | B-57 exposes no catalog-readable all-warehouse usage flag/view/RPC. To fail closed, all variants loaded from product_variants are currently locked against identity changes/deactivation; newly created unsaved rows remain editable. This is safer than incorrectly treating a used variant as unused, but stricter than the CAT-02 decision to lock only critical fields after stock movement. |
| B-57 ProductSection | PARTIAL pending CI | Implements isDirty, dirtyChanges, validate, buildPayload, onSaved, and discard. Sends only documented top-level variants and documented item keys; never sends variant_key; maps variant_id_map and color_id_map. unit_id is sent only if supplied, but no unit selector is implemented because V16 remains open and no unit option source was included in the P7 preview contract. |
| Responsive UI | PARTIAL pending CI | Uses Core AppDataView so desktop uses the table and mobile uses cards; widget matrix covers 390/768/1366 × RTL/LTR × Light/Dark. |
| Architecture guard tests | PENDING CI | catalog_details_boundaries_test and lookup_picker_template_guard_test are expected in the full sharded test suite; no local Flutter run was performed. |

### Required follow-up requests / decisions
1. Backend: provide a catalog.manage-readable, all-warehouse variant-usage source (for example a view/RPC returning variant_id and has_stock_movement) so P7 can lock only critical fields on actually-used variants. A direct stock_movements query is not sufficient if RLS hides warehouses outside the user's current inventory scope.
2. Backend/schema owner: decide whether is_sku_manual should be persisted. B-57 currently accepts sku only; without a durable flag, the client cannot distinguish a generated SKU from a manually overridden one after reload.
3. Product/backend decision: define the SKU color token for simple and composite product colors. Options: (A) use the reference colors.code for simple colors and define deterministic ordered aggregation for composite components/parts; (B) introduce a product_color-level immutable code; or (C) retain X for composite colors. P7 keeps X until this rule is explicit.
4. Product owner: confirm whether unit_id is required for any product type (V16 remains open); if yes, define whether the unit is selected per variant or once for the product.
5. Backend/UI contract: T4 requests duplicate-SKU preflight, but B-57 only documents the global unique constraint and response failure; the current synchronous ProductSection.validate can catch duplicates within this product draft, while global preflight needs an approved read contract or asynchronous validation path.

### Verification
- GitHub Actions status is tracked by PR #137; final verification must target the final PR head SHA, including this report update.
- Flutter format/analyze/tests were not run locally. Chrome/browser runtime and REST/JWT B-57 acceptance remain NOT_VERIFIED.
- PR #137 remains Draft and open against vscode; no merge or automatic merge was performed.
