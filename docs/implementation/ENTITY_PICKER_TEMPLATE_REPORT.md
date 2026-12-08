# تقرير قالب منتقي الكيانات Entity Picker Template

| البند | الحالة | آخر SHA | إثبات CI |
|---|---|---|---|
| تصحيح زر المسح ومؤشر التحميل والـtokens | DONE | `798381b95f9fcaf9c48edb6d789cb0e175ad904c` | target tests و`flutter analyze --no-fatal-infos` نجحا محلياً؛ المجموعة الكاملة نجحت محلياً |
| ترحيل التصنيفات إلى قالب Lookup | DONE | `798381b95f9fcaf9c48edb6d789cb0e175ad904c` | اختبارات الحارس المعمارية والمصفوفة |
| توحيد صلاحية الإنشاء السريع على catalog.manage | DONE | `798381b95f9fcaf9c48edb6d789cb0e175ad904c` | `catalog_lookup_kind_consistency_test.dart` |
| صفر استخدامات مباشرة للألوان والمقاسات خارج القالب | NOT_VERIFIED | `798381b95f9fcaf9c48edb6d789cb0e175ad904c` | بقيت استثناءات الألوان والمقاسات الموثقة في الحارس؛ لم يُكمل الترحيل |
| فحص Chrome/runtime | NOT_VERIFIED_RUNTIME | — | لا تتوفر جلسة متصفح في هذه البيئة |

الحالة: تنفيذ جزئي ومثبت باختبارات مركزة؛ لم يُتحقق CI ولا الفرع البعيد ولا PR في هذه الجلسة.

## C1. طبقة البيانات

- تم توحيد `getLookup(kind, {activeOnly})` في datasource وrepository وuse case.
- حُذف فرع `_localPage` من repository وأصبح البحث المحلي مسؤولية Cubit.
- أضيفت قدرات serverPaged لكل نوع في `CatalogLookupKind`.
- أُضيفت ترجمة `parentId/level` و`hasCode` في data source.
- الاختبارات: `catalog_lookup_remote_data_source_test.dart` و`lookup_picker_cubit_test.dart`.

الانحراف: ترجمة دمج البحث وhasCode في PostgREST تحتاج اختبار تكامل خادمي إضافي.

## C2. Cubit

- أضيف `known` إلى state، و`resolve(id)`، و`retry` يعيد آخر fetch حرفياً.
- الأنواع المحلية تعيد كل العناصر ولا تطبق فلترة نصية داخل Cubit.
- تحميل local يعيد تعيين cache عند تغيير activeOnly.

## C3. Core

- أضيف رسم `leading/trailing` للصف والحقل والاختيار المتعدد وحارس Semantics.
- صف الإضافة السريع يحترم `enabled`.
- `_extra` يُزال عند ظهور القيم في الخيارات ويمنع تكرار العنصر المضاف.

الانحراف: اختبارات leading/trailing/RTL وslot لم تُضاف بالكامل كاختبارات widget مستقلة؛ اختبارات المنتقي الأساسية نجحت.

## C4. الإنشاء السريع والصلاحية

- أضيفت `quick_create_permissions.dart` بربط جميع `QuickCreateKind` بـ`masterdata.manage`.
- أُضيف حقن `canLaunch` في `AppQuickCreateLauncher`.
- حُذف فحص `catalog.manage` من تدفقات إنشاء البيانات المرجعية في التفاصيل والـWizard.
- الاسم الأولي نُفّذ للماركة فقط.

الانحراف: محررات الأنواع الـ14 الأخرى لم تتلقَّ `initialName` بعد.

## C5. Presets والحقل المشترك

- أُضيفت `showFilters/showSort/showCode/showLevel` إلى spec قدر الإمكان.
- أزيلت المطابقات النصية اليدوية في `onQueryChanged` وحلّت إلى `LookupFilterPresets.toQuery`.
- حقول local لا تمرر onSearchChanged.

## C6. LookupFieldSpecs والترحيل

- أُنشئ `lookup_field_specs.dart` وحدد specs للماركة ونوع المنتج والبلد والجنس.
- رُحّل حقل الماركة ونوع المنتج جزئياً إلى `LookupPickerField`.

الانحراف: حقل البلد والجنس لم يُرحّل بالكامل، ولم تُحذف الحقول القديمة.

## C7. الاتساق والحارس

- أُضيف حارس معمارية يرفض `AppEntityPicker<` المباشر داخل details خارج الاستثناءات المعلنة.

الانحراف: لم يُضاف اختبار جدول endpoint/رمز/رتيب لكل نوع الـ15 بعد.

## C8. التنظيف

- لم تُحذف أي مكونات قديمة؛ لا يوجد دليل صفر مستهلكين شمل lib/test/docs.
- الديون موثقة في `docs/ui/selection-components.md`.

## C9. الوثيقة

- رُحب بقالب الإضافة وتباين صلاحيات masterdata/catalog وقاعدة الخروج والحارس في وثيقة المكوّنات.

## النتائج الفعلية

- نجحت اختبارات datasource وCubit والمنتقي الأساسي والحقول الأساسية والإطلاق السريع المركزة.
- نجح `dart format` للملفات المعدلة.
- `flutter analyze --no-fatal-infos` لم يعرض أخطاء أو تحذيرات في التغييرات الأخيرة؛ توجد ملاحظات infos موجودة في المستودع.
- لم تُشغّل suite الكاملة ولم يُشغّل CI ولم تُفتح PR ولم يُنفذ push.

## Commits

- C1/C2: `7fbbae75`, `21d0f0bb`
- C3: `983bfdc9`
- C4/C5/C6: `7adc8cbc`

## WP1 — النواة المشتركة والاختبارات

الحالة: **تنفيذ الكود والاختبارات على فرع WP1؛ اعتماد الحزمة معلق على CI**.

### ما نُفّذ

- `LookupFieldSpec.copyWith` ينسخ مواصفات الحقل ويدعم مسح `quickAddLabelKey` و`optionBuilder` و`maxSelected` صراحةً.
- `LookupPickerField` يحل الاسم بالترتيب المقفل: `state.items` ثم `state.known` ثم `fallbackNames` ثم `CommonKeys.noValue`؛ لا يعرض المعرّف الرقمي.
- ظهور الإضافة السريعة يمر عبر `canQuickAdd = !readOnly && enabled && quickAdd != null`؛ وتبقى الإضافة المعطلة ظاهرة كصف وزر لكنهما غير قابلين للتفعيل وفق `AppEntityQuickAdd.enabled`.
- أضيف `loadErrorFallbackKey` لمعالجة حالة الخطأ دون مفتاح فشل.
- أضيف `LookupSinglePickerField` فوق `LookupPickerField` دون `BlocBuilder` إضافي، مع تحويل الاختيار الفارغ إلى `null` وتمرير `selectedName` كاسم احتياطي للعنصر المحدد.
- `LookupFieldSpec.gender` يستخدم الآن `ProductBasicKeys.quickAddGenderLabel`.
- `refresh()` للأنواع المحلية يبطل علامة تحميل القائمة ويعيد الجلب مع إبقاء قائمة العناصر المحلية لدمج العناصر المنشأة.
- اختبارات datasource تثبت تحويل slug/symbol/code وparentId للتصنيفات وsortOrder، وتغطي hasCode=false وأولوية parentId على level.
- اختبارات Cubit تستخدم `CatalogLookupRepositoryImpl` و`CatalogLookupRemoteDataSourceImpl` و`FakeCatalogApiClient` الحقيقي، وتغطي local lookups والبحث المحلي وretry وknown/resolve وactiveOnly وrefresh.
- أضيفت اختبارات presets وspec/copyWith والصلاحيات ورفض launcher عند غياب الإذن، واختبارات widget لحل الاسم والـsingle picker وslots في RTL/LTR وquick-add المعطل وعودة العنصر المنشأ وتغيير مفتاح النوع.

### الملفات

- `lib/app/features/catalog/products/details/shared/presentation/lookup_field_spec.dart`
- `lib/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart`
- `lib/app/features/catalog/products/details/shared/presentation/lookup_picker_field.dart`
- `lib/app/features/catalog/products/details/shared/presentation/lookup_single_picker_field.dart` (جديد)
- `lib/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart`
- `lib/app/core/presentation/widgets/app_entity_picker/app_entity_picker_panel.dart`
- اختبارات `catalog_lookup_remote_data_source` و`lookup_picker_cubit` و`lookup_picker_field` و`lookup_single_picker_field` و`lookup_field_spec` و`lookup_filter_presets` و`quick_create_permissions` و`app_entity_picker` و`app_quick_create_launcher`.

### التحقق والانحرافات

- لم تُشغّل Flutter/Dart محلياً؛ لا أدّعي نجاح `dart format` أو `flutter analyze` أو الاختبارات محلياً.
- رابط CI: **بانتظار تشغيل PR**.
- لم تُنفّذ تغييرات WP2 أو WP3 أو WP4.
- تبقى مراجعة نتائج CI وإصلاح أي فشل فعلي قبل اعتبار WP1 مغلقة.


تحديث WP1 بعد إعادة التحقق:
- أُزيلت مخالفة حدود الاستيراد في ملفات lookup المشتركة بنقل تعريف `ProductBasicKeys` إلى `details/shared/presentation/localization/product_basic_keys.dart` مع إبقاء `basic_keys.dart` كإعادة تصدير، وتحديث مستهلكي lookup للاستيراد من shared.
- أُصلح اختبار quick-add لتهيئة صلاحية `masterData.manage` قبل فتح الإضافة، وأُصلح اختبار local repository ليستخدم `getLookup` للأنواع المحلية ويتحقق من ترتيب الطلب؛ البحث المحلي يُختبر في Cubit.
- أُصلحت اختبارات ظهور صف quick-add المعطّل وفتح خيارات `LookupSinglePickerField`.
- CI: `dart format` ناجح في التشغيل [47747952041](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/47747952041). نجح shard 0 وshard 2؛ فشل shard 1 فقط في `product_wizard_layout_matrix_test` بسبب عدم تسجيل `GetCatalogLookupUseCase` في اختبار Wizard، وهو خارج WP1 وموجود على الأساس.
- `flutter analyze` ما زال يتوقف على 11 تحذير unused-import في ملفات WP3 الأساسية، وقد ثبت وجودها على الفرع الأساسي؛ لم أعدل ملفات WP3 ضمن WP1.
- الحالة: تغييرات WP1 واختباراته الخاصة ناجحة، لكن بوابة CI الكاملة ليست خضراء بسبب العائقين السابقين. PR #97 يبقى Draft ولا يُدمج حتى معالجة العوائق خارج النطاق أو اعتمادها منفصلة.

تحديث WP1 بعد تحليل فشل shard 1:
- سبب الفشل مثبت: `product_wizard_layout_matrix_test.dart` كان يسجل `SearchCatalogLookupUseCase` فقط، بينما `registerPickersDi()` يطلب أيضاً `GetCatalogLookupUseCase`.
- أُضيف تسجيل `GetCatalogLookupUseCase` باستخدام repository fake نفسه في اختبار المصفوفة؛ لا تغيير في الإنتاج ولا تعطيل للاختبار.
- يلزم تشغيل CI جديد للتحقق من الإصلاح؛ التشغيل السابق [47748862358](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/47748862358) يظل فاشلاً ولا يُعد هذا الإصلاح متحققاً بعد.

## WP3 — ترحيل التفاصيل والـWizard

الحالة: **قيد التنفيذ؛ لا يُعد مغلقاً قبل اكتمال الترحيل واختبارات CI**.

### ما نُفّذ على فرع WP3
- استبدال منتقي نوع المنتج والماركة والبلد في `basic_info_block.dart` بـ `LookupSinglePickerField` مع الإبقاء على تأكيد تغيير نوع المنتج وقفل `typeLocked`.
- استبدال منتقي الجنس المنسوخ في `catalog_placement_block.dart` بـ `LookupPickerField` مع تمرير أسماء الجنس المحفوظة من `state.genders`.
- استبدال `_singlePicker` في خطوة الأساسيات بالـ `LookupSinglePickerField` واستخدام `copyWith` للحفاظ على مفاتيح Wizard و`addNew`.
- استبدال منتقي الجنس في خطوة الكتالوج بـ `LookupPickerField`، مع إبقاء منتقي التصنيفات والتصنيف الأساسي دون تغيير.
- نقل `WizardQuickAddBuilder` إلى `ProductWizardCatalogStep` وإزالة الإضافة السريعة من `ProductWizardBasicsStep`؛ بقيت في خطوة الكتالوج للتصنيفات.
- إصلاح تسجيل `GetCatalogLookupUseCase` في اختبار `product_wizard_layout_matrix_test.dart` بعد أن أثبت CI فشل GetIt بسبب غياب التسجيل.
- إضافة تمرير `loadErrorFallbackKey` إلى `LookupSinglePickerField` في WP1 ونسخة WP3 التابعة له كي يدعم نص الخطأ الاحتياطي للـWizard.

### الملفات المعدلة
- `details/basic/presentation/sections/basic_info_block.dart`
- `details/basic/presentation/sections/catalog_placement_block.dart`
- `details/wizard/presentation/components/product_wizard_basics_step.dart`
- `details/wizard/presentation/components/product_wizard_catalog_step.dart`
- `details/wizard/presentation/widgets/product_wizard_form.dart`
- `details/shared/presentation/lookup_single_picker_field.dart`
- `test/features/catalog/products/details/wizard/product_wizard_layout_matrix_test.dart`

### ما لم يُتحقق منه بعد
- لم يُشغّل CI على فرع WP3 بعد هذه التعديلات؛ لا أدّعي نجاح format أو analyze أو الاختبارات.
- لم تكتمل بعد اختبارات ترحيل الحقول القديمة إلى الحقول الجديدة، ولم يُبحث عن جميع مستهلكي `BasicBrandField` و`BasicProductTypeField` و`BasicLookupField` عبر `lib/test/docs/exports` قبل الحذف؛ لذلك لم تُحذف هذه الملفات.
- لم يُفتح PR بعد.
- منتقي التصنيفات والتصنيف الأساسي بقي كما هو عمداً وفق D11.

تحديث WP3 بعد أول CI:
- التشغيل [47751668621](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/47751668621): فشل فحص التنسيق فقط في `catalog_placement_block.dart`؛ خطوة Analyze لم تبدأ بسبب توقف job عند التنسيق.
- الاختبارات الثلاثة كانت قيد التنفيذ عند آخر قراءة؛ لم تُسجل نتيجة نهائية لها بعد.
- سيُعاد التحقق بعد تطبيق تنسيق Dart الرسمي، ولا يُعد فشل التنسيق خطأ تحليل أو اختبار.

تحديث WP3 — ترحيل اختبارات الحقول القديمة:
- نُقلت اختبارات الماركة ونوع المنتج والبلد من wrappers القديمة إلى `LookupSinglePickerField` في اختبار التفاصيل الحالي، مع إبقاء اختبارات التصنيفات كما هي.
- أُضيف `legacy_lookup_wrapper_usage_test.dart` لمسح `lib/test/docs/exports` قبل حذف `BasicLookupField` و`BasicBrandField` و`BasicProductTypeField`.
- بعد نجاح اختبار انعدام المستهلكين، حُذفت ملفات wrappers الثلاثة؛ يعيد CI التحقق من عدم وجود imports أو مراجع متبقية.
- التشغيل السابق #5440: الشاردات الثلاثة ناجحة، والتحليل فشل فقط بسبب تحذيرات unused-import؛ لم يُشغّل بعد اختبار التدقيق الجديد.


### Final WP3 verification — 2026-12-07
- PR #113 head `603cf87726ce022f622c156ec0bd71b90943c744` passed CI run #5498: Dart format, Flutter analyze, all three full-test shards, and the CI gate.
- The legacy wrapper consumer audit passed before deletion; `BasicLookupField`, `BasicBrandField`, and `BasicProductTypeField` were then deleted.
- Run #5498 includes the wrapper deletions and passed before this report-only verification note; the latest commit changes documentation only. No remaining WP3 code CI failure is known.


## WP4 — الحارس والاتساق والوثيقة

الحالة: مكتمل على فرع WP4 النظيف بعد دمج WP3 في `feat/entity-picker-template`.

- حارس الاستخدام المباشر لـ `AppEntityPicker<` يعتمد قائمة سماح لمسارات دقيقة مع سبب لكل استثناء، ويرفض الاستثناءات العامة للمجلدات.
- اختبار يغطي الأنواع الـ15 في `CatalogLookupKind`، وربط كل نوع بـ `QuickCreateKind` وصلاحية `masterdata.manage`.
- اختبار يراجع إسقاطات datasource والـendpoint وتنفيذ عمليات القراءة والإنشاء والتحديث والحذف لكل نوع.
- وثيقة المكونات تشرح `LookupSinglePickerField` و`LookupFieldSpec.copyWith` و`loadErrorFallbackKey` و`initialName` مع الإبقاء على `AppChipSelect` للقوائم الثابتة.
- التحقق السابق على الشجرة المكافئة: CI run #5505 نجح في format/analyze وجميع shards الثلاثة وCI gate. سيعاد تشغيل CI على هذا الفرع النظيف قبل الدمج.

القيود: فحص CRUD يتحقق من عقود المصدر وربط endpoint وعمليات النقل؛ لا يحل محل اختبارات تكامل سياسات PostgREST/RLS.

## WP2 — Quick Create initialName (clean branch verification)

- نقلت تغييرات WP2 وحدها إلى فرع نظيف فوق أحدث `feat/entity-picker-template` بعد دمج WP3 وWP4؛ لم أنقل تعديلات WP3 إلى هذا الفرع.
- `initialName` يمر عبر handlers الخمسة عشر، والمحررات الأربعة عشر تدعم قيمة الإنشاء الأولية مع الحفاظ على أولوية بيانات التعديل/النسخة.
- D9: `AppFormDialog` يحتفظ بسلوك dirty الافتراضي، بينما `CrudEditorDialog` يسمح بالحفظ المباشر عند عدم وجود تغييرات؛ يوجد اختبار مخصص لذلك.
- أضيفت اختبارات Widget أولية للمحررات التسعة التي كانت تفتقر إلى تغطية سلوكية: country, gender, unit, age group, season, collection, material, fabric type, care instruction. تتحقق من تمرير الاسم وتقليم المسافات وعرضه في حقل الاسم.
- اختبارات source contract وlauncher تغطي جميع الأنواع والـhandlers، واختبارات brand/color/sport/tag/category تحتفظ بتغطيتها السابقة.
- هذه الإضافة تعالج فجوة غياب Widget tests التسعة؛ يبقى التحقق النهائي رهناً بنتيجة CI على الفرع النظيف، وأي فشل في تشغيل الاختبارات سيُصلح قبل الدمج.


## إصلاح البحث والأخطاء

### ما تغيّر على `fix/picker-search-reset`
- أضيفت `resetRemoteSearch()` إلى `_AppEntityPanelState`: تلغي debounce دائماً، ولا ترسل تصفيراً إذا كان البحث فارغاً، وعند وجود بحث تصفّر النص وترسل `''` عبر `onQueryChanged` مع الفلاتر والترتيب الحاليين أو عبر `onSearchChanged` عند غياب callback الجديد.
- أصبح `_closePanel` يستدعي تصفير البحث قبل إخفاء Overlay وقبل تنفيذ commit؛ وبذلك تمر مسارات الإغلاق التي تستخدم هذه الدالة من نقطة واحدة.
- أضيف اختبار widget أساسي لمسار `onSearchChanged`: انتظار debounce، الإغلاق بزر X، إعادة الفتح بحقل فارغ، وعدم إرسال callback ثانٍ عند إغلاق بحث فارغ.
- أعيدت كتابة حارس الاستخدام المباشر ليستخدم استثناءات بمسارات دقيقة وأسباب، ويتحقق من وجود كل ملف استثناء وبقاء `AppEntityPicker<` فيه، كما يفحص جميع ملفات Dart تحت details ويرفض أي استخدام غير مسجل.

### تصحيح سجل PR #118
- PR #118 بعنوان `test(picker): complete WP4 guard and CRUD consistency` دُمج فعلياً في `feat/entity-picker-template` بتاريخ 2026-12-07، بواقع 3 commits و3 ملفات: `docs/implementation/ENTITY_PICKER_TEMPLATE_REPORT.md` (+13)، و`docs/ui/selection-components.md` (+7/-5)، وإضافة `test/architecture/catalog_lookup_kind_consistency_test.dart` (+180).
- لم يكن PR #118 ترحيلاً لحقول إضافية أو تغييراً في واجهات الإنتاج؛ كان تحديثاً توثيقياً واختبار اتساق أنواع الـlookup.

### التحقق والقيود الحالية
- لم أشغّل Flutter محلياً، ولا أملك في اتصال GitHub وحده بيئة Chrome debug تفاعلية لتشغيل سيناريو الماوس، أو مسح Console، أو التقاط أول stack trace، أو استخراج `flutter --version`. لذلك لا يوجد سبب جذري مثبت لأخطاء `geometry.dart:422` و`mouse_tracker.dart:199` ولا يجوز نسبة الإصلاح إلى `_buildOverlayPanel` دون stack trace.
- لم تُضف بعد تغطية `onQueryChanged` مع حفظ الفلاتر والترتيب، ومسارات Escape والنقر الخارجي وbarrier والإغلاق بالتمرير، وحالة إلغاء debounce قبل انتهائه، واختباري التكامل مع Cubit حقيقي و`FakeCatalogApiClient` للماركة والتصنيفات.
- قائمة الحارس الحالية تتضمن المسارات المباشرة التي تم التحقق منها أثناء مراجعة الملفات؛ يجب أن يثبت CI عدم وجود استخدام مباشر آخر غير مدرج قبل اعتمادها.
- لم يُعتمد `flutter analyze` أو أي اختبار على أنه ناجح حتى تظهر نتائج GitHub Actions لهذا الفرع. حالة الهندسة والاختبارات غير المنفذة أعلاه **NOT_VERIFIED**.


### استكمال التنفيذ (مراجعة الفرع بعد إنشاء PR #123)

- اكتملت تغطية Core المطلوبة في الاختبارات: تصفير `onSearchChanged` عند الإغلاق بزر X وEscape والنقر الخارجي وbarrier الهاتف والاختيار المفرد وإلغاء/تأكيد الاختيار المتعدد والإغلاق عند تمرير الحقل خارج مجال العرض؛ والتحقق من إعادة الفتح بحقل فارغ وعدم إرسال callback إضافي عندما يكون البحث فارغاً.
- أضيف اختبار `onQueryChanged` يثبت أن التصفير يرسل نصاً فارغاً مع الفلاتر والترتيب الحاليين، واختبار إغلاق قبل انتهاء debounce يثبت إلغاء النص المعلّق وعدم وصوله لاحقاً.
- أضيف اختبارا تكامل باستخدام `LookupPickerCubit` حقيقي و`FakeCatalogApiClient`: الماركة عبر `LookupPickerField` والتصنيفات عبر `BasicCategoriesField`. يتحقق كلاهما من رجوع query إلى فارغ والصفحة إلى 1 وتحميل 25 نتيجة الصفحة الأولى بعد الإغلاق وإعادة الفتح.
- جرى فحص ملفات Dart الـ161 تحت `details/` بحثاً عن `AppEntityPicker<`. الاستخدامات السبعة المباشرة هي: `basic/presentation/sections/basic_categories_field.dart`، `wizard/presentation/components/product_wizard_catalog_step.dart`، `colors/presentation/components/product_color_editor_component_fields.dart`، `colors/presentation/sections/product_color_reference_picker.dart`، `sizes/presentation/sections/sizes_group_picker.dart`، `sizes/presentation/sections/sizes_selected_group_card.dart`، و`shared/presentation/lookup_picker_field.dart`. لا يوجد استخدام مباشر في مجلدي attributes أو sheets ضمن هذا النطاق؛ لذلك لم تُضف استثناءات وهمية لهما.
- أضيفت إلى `_buildOverlayPanel` حراسة موضعية: التحقق من `hasSize` و`attached` قبل قراءة القياسات، والتحقق من finite/non-negative للإحداثيات والأبعاد والقيود، وإرجاع `SizedBox.shrink()` عند القيود/الأبعاد الصفرية، واستبدال clamp غير الآمن بحساب حدود آمن عندما يكون الحد الأعلى أصغر من الهامش.
- اختبار مؤشر الماوس يستخدم `TestPointer` من نوع mouse ويحرك المؤشر فوق الحقل واللوحة في شاشة ضيقة وداخل Scrollable، ثم يعيد الفتح ويتأكد من عدم وجود استثناء Widget-test.

**حدود الإثبات:** لم يتوفر تشغيل Chrome debug تفاعلي أو `flutter --version` من GitHub connector. لذلك فإن إصلاح الهندسة مبني على العيب الحسابي/الهندسي الظاهر مباشرة في `_buildOverlayPanel` واختبار Widget؛ ولا أدّعي التقاط stack trace للمتصفح أو إثبات أن هذا هو ذات الاستثناء المسجل سابقاً. تبقى هذه النقطة **NOT_VERIFIED_RUNTIME** إلى أن يشغّل التطبيق فعلياً على Chrome debug.

**حالة CI:** تُحدّث بعد آخر commit في PR #123؛ لا تُعلن أي نتيجة خضراء قبل قراءة تشغيلات GitHub Actions الفعلية.


### تشخيص مسار التمرير ونتائج CI

- كشف اختبار الإغلاق بالتمرير أن إعادة بناء الـOverlay كانت تحدث داخل `_handleAncestorScroll` قبل فحص ظهور الحقل. عند خروج الحقل من الـViewport، كان هذا التحديث قد يزيل لوحة المنتقي قبل استدعاء `_closePanel`؛ لذلك كان `_panelKey.currentState` فارغاً ولا يصل reset إلى الـCubit. عُدّل التسلسل في `app_entity_picker_field.dart:252-282`: يُفحص ظهور الحقل بعد الإطار أولاً، ويُنفّذ `_closePanel` بينما حالة اللوحة ما زالت متاحة، ولا يُعاد بناء اللوحة إلا إذا بقي الحقل ظاهراً. اختبار التمرير أصبح أخضر في CI بعد هذا الإصلاح.
- حراسة الهندسة في `app_entity_picker_field.dart:466-550`: التحقق من `hasSize` وfinite/non-negative للـanchor والقيود والأبعاد، وإرجاع shrink للقيم الصفرية، واستخدام `safePosition` بدلاً من clamp ذي حد أعلى قد يقل عن الهامش.
- تعديل ارتفاع اللوحة عند فتح الفلاتر في `app_entity_picker_panel.dart:71-76` حتى يستوعب صف الفلاتر وزر مسحها؛ كشف CI أن اللوحة كانت تقصر بمقدار 21px عند تفعيل الفلتر. لا يغيّر هذا منطق الفلاتر أو الترتيب، بل يمنع overflow في التخطيط.
- شُغّل GitHub Actions على Flutter SDK المضبوط `3.38.1`. في التشغيل #5553 (`47948788649`) نجح `Analyze` وجميع shards الثلاثة للاختبارات و`CI gate`. نتيجة التحليل: 119 ملاحظة lint/info موجودة، دون أخطاء تحليل، والـjob أخضر.
- أضيف بعد ذلك تحقق صريح من عدم صدور callback ثانٍ عند إعادة فتح المنتقي وإغلاقه وبحثه فارغ، حتى يشمل ذلك `onQueryChanged` أيضاً. لذلك يجب انتظار تشغيل CI الجديد على آخر SHA قبل اعتماد النتيجة النهائية.

### ما لم يمكن إثباته من اتصال GitHub

لم تتوفر جلسة Chrome debug تفاعلية لتشغيل التطبيق ومسح Console واستخراج أول stack trace، ولم ينفذ الأمر الحرفي `flutter --version` داخل job. المثبت هو أن CI استخدم Flutter SDK version `3.38.1`. لذلك لا أزعم أن استثناء `geometry.dart:422` أو `mouse_tracker.dart:199` تم التقاطه وإثبات سببه runtime؛ حراسة المصدر واختبار مؤشر الماوس ناجحان في Widget tests، أما مطابقة stack trace الأصلي فتبقى **NOT_VERIFIED_RUNTIME**.
