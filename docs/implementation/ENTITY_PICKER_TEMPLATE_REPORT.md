# تقرير قالب منتقي الكيانات Entity Picker Template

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

## WP2 — الاسم الأولي لمحررات Quick Create

الحالة: تنفيذ أولي للكود؛ اختبارات المحررات الـ14 واختبار تغطية كل handlers وCI ما زالت قيد الاستكمال.

- أضيف تمرير `initialName` إلى handlers الخمسة عشر في `AppQuickCreateLauncher`، بما فيها الأنواع المحلية والمقسّمة من الخادم.
- أضيف استقبال `initialName` إلى محررات product type وcategory وcolor وcountry وgender وunit وage group وseason وcollection وsport وtag وmaterial وfabric type وcare instruction. محرر brand كان يستقبل الاسم مسبقاً.
- قيمة الاسم المسبق تُقصّ المسافات الخارجية، وتُستخدم فقط كقيمة إنشاء افتراضية عند غياب الكيان الحالي؛ قيم edit/seed الموجودة لها الأولوية.
- أُصلح اشتقاق slug عند فتح محرر brand، وأُضيف اشتقاق slug للـtag. محرر category يمرر الاسم المسبق إلى CategoryFormCubit حتى تتطابق قيمة الحقل وحالة الحفظ والـslug.
- مراجعة D9: `CrudEditorDialog` يفعّل الحفظ عندما لا يكون مشغولاً (`saveEnabled: !busy`) ولا يشترط dirty؛ التحقق من الحقول يتم عند الضغط على الحفظ. لم يظهر مبرر لتعديل Core المشترك.
- الاختبارات المطلوبة المتبقية: تغطية trim/edit-isolation/derived-fields/save لكل محرر، واختبار أن جميع `QuickCreateKind.values` تمرر `initialName` إلى handler الصحيح.
- لا توجد تغييرات backend أو database أو packages، ولا تغييرات في WP3/WP4.


تحديث تغطية الاختبارات:
- أضيف اختبار يغطي كل `QuickCreateKind.values`، ويتحقق من وجود default handler ومن تمرير `initialName` إلى handler.
- أضيفت اختبارات سلوكية لاسم الإنشاء المسبق في brand وcolor وsport وtag؛ اختبار brand يحفظ مباشرة دون إعادة كتابة الاسم، واختبار tag يتحقق من اشتقاق slug والحفظ.
- لا تزال اختبارات UI المماثلة للمحررات العشرة الأخرى مطلوبة؛ لذلك WP2 غير مغلق بعد.

تحديث إعادة الأساس بعد دمج WP1:
- أُنشئ فرع WP2 جديد من أحدث `feat/entity-picker-template` بعد دمج WP1، ونُقلت إليه تغييرات المحررات والـlauncher والاختبارات؛ لذلك لم يعد يعتمد على نسخة lookup القديمة.
- تشغيل WP2 السابق على الفرع القديم كشف إخفاقات تابعة لنسخة WP1 القديمة: اختبار الحدود بسبب استيراد ProductBasicKeys من basic، واختبار local lookup الذي استدعى searchLookup لنوع محلي، واختبار quick-add دون تسجيل AccessCubit. تغييرات WP1 المدمجة تعالج هذه النقاط.
- اختبار category initialName كان يفشل بسبب غياب ترجمات عناوين وأزرار CrudEditorDialog في Localization test fixture؛ أضيفت مفاتيح categories.add/edit/editorSubtitle/save/cancel/title إلى fixture. يلزم CI جديد للتحقق.
- لم تكتمل اختبارات المحررات العشرة التي لا تملك اختبارات سلوكية مخصصة بعد؛ WP2 ما زال غير مغلق.

تحديث اختبار التصنيف في WP2:
- بقي فشل اختباري initialName للتصنيف بعد إضافة مفاتيح الترجمة، واتضح من CI أن الاختبار كان يركّب `CategoryEditorDialog` مباشرة داخل `Scaffold` بدلاً من فتحه عبر `showAppFormDialog`؛ لذلك كان يختبر layout غير مدعوم وينتج overflow ضخم.
- أُضيف helper يفتح المحرر عبر `showAppFormDialog` الحقيقي، مع الإبقاء على assertions للاسم والـslug في الإنشاء وعدم تأثير initialName في التعديل.
- يلزم تشغيل CI جديد للتحقق من إصلاح الاختبار.

تحديث WP2:
- اختبار التحليل بعد إصلاح overflow أكد أن التنسيق ناجح (`dart format: 0 changed`) وأن الخطأ التنفيذي الوحيد هو نسيان استيراد `app_form_dialog.dart` الذي يعرّف `showAppFormDialog` في fixture.
- أُضيف الاستيراد؛ يلزم CI جديد للتحقق من الاختبارين بعد إصلاح مسار العرض.


تحديث فحص عقود WP2:
- أُضيف `test/architecture/quick_create_initial_name_contract_test.dart` للتحقق من استقبال وتقليم `initialName` في المحررات التسعة التي كانت اختبارات سلوكها ناقصة، مع التأكد من أولوية اسم الكيان الحالي في وضع التعديل.
- الاختبار نفسه يتحقق من وجود handlers لكل `QuickCreateKind` الخمسة عشر ومن تمرير `initialName` لكل محرر من `AppQuickCreateLauncher`.
- هذا اختبار عقد مصدر (source-level regression guard)، ولا يحل محل اختبارات Widget السلوكية المطلوبة لـtrim/edit-isolation/derived-fields/direct-save للمحررات التسعة.
- لم يُشغّل Flutter محلياً في بيئة هذه الجلسة؛ يلزم CI للتحقق من صلاحية الاختبار والتنسيق. WP2 ما زالت مفتوحة.
