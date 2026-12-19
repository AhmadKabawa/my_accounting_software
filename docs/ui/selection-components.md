# مكوّنات اختيار الكيانات

قبل أي كيان أو وحدة جديدة طبّق [قائمة فحص EntityPicker](entity_picker.md) وسجّل نعم/لا في Brief؛ ما يلي وصف قوالب المنتج لا سجل عالمي لجميع الكيانات.

## أي مكوّن لأي حاجة

| الحاجة | المكوّن المعتمد | ملاحظة |
|---|---|---|
| حقل اختيار كيان من الكتالوج (مفرد أو متعدد) | `LookupPickerField` أو `LookupSinglePickerField` فوق `AppEntityPicker` | الاستخدام الافتراضي في تفاصيل المنتج |
| إضافة عدة عناصر إلى جدول | `LookupPickerField` أو `CoreEntityPickerField` بوضع multi وفق النطاق | يعيد `List<T>`؛ لا استعمال مباشر لـ AppEntityPicker في feature |
| قائمة قصيرة ثابتة (حالة أو نوع أو enum) | `AppChipSelect` أو `AppDropdownMenu` | ليست كياناً من الكتالوج |
| قائمة lookup محلية تملك الميزة مصدرها | `LocalLookupPickerField` | يكيّف القائمة المملوكة للميزة مع `LookupPickerCubit.fromItems` والقالب المشترك |
| AppLookupPicker والـ wrappers القديمة | محذوفة | يمنع رجوعها legacy_lookup_wrapper_usage_test.dart |
| `CoreEntityPickerField` | الحقول العامة خارج تفاصيل المنتج | الاختيار العام للكيانات والحقول المرجعية |
| `LookupPickerField` / `LookupSinglePickerField` | تفاصيل المنتج | قوالب الاختيار المملوكة لتفاصيل المنتج |
| `SearchableDropdown` | قائم للفلاتر والحالات الحالية | لا تستبدله تلقائياً؛ يبقى في مواضعه القائمة |
| `AppQuickCreateDialog` | خارج مسار الإضافة السريعة الموحدة | لا يُستخدم في كود جديد |

## كيف أضيف حقل اختيار جديد لتفاصيل المنتج (غير الكتالوج يتبع entity_picker.md)

1. أضف spec في ملف الإعدادات المركزي.
2. استخدم `LookupSinglePickerField(spec: LookupFieldSpecs.<name>, ...)` للاختيار المفرد أو `LookupPickerField(...)` للمتعدد.
3. خصّص النصوص دون نسخ spec باستخدام `LookupFieldSpecs.<name>.copyWith(labelKey: ..., quickAddLabelKey: ...)`؛ استخدم `loadErrorFallbackKey` عند اختلاف نص الخطأ.
4. إذا تقررت الإضافة السريعة في Brief، أضف `initialName` إلى `showXEditor` والـdialog؛ املأ حقل الاسم الأساسي عند الإنشاء فقط بعد `trim`، ولا تغيّر قيمة التعديل أو التكرار. احسب الحقول المشتقة باستدعاء دالة الاشتقاق نفسها المستخدمة عند الكتابة.
5. عند اعتماد الإضافة السريعة اربط المحرر بـ `QuickCreateKind` ومعالج `AppQuickCreateLauncher`، وأضف صلاحية `masterdata.manage` إلى جدول `QuickCreatePermissions` واختبارات الإنشاء السريع؛ صلاحية تعديل تعريف المنتج نفسه تبقى `catalog.manage`.
6. عرّف الكتالوج وقدراته في `CatalogLookupKind`.
7. استخدم `LookupFilterPresets` و`LookupSortPresets` دون نسخ الفلاتر.
8. عند اعتماد الإضافة السريعة للمنتج استخدم `ProductDetailsQuickAdd.quickAdd` فقط.

## أنواع الكتالوج الـ18

| النوع | مقسّم من الخادم | فلتر الرمز | ترتيب الاسم | ترتيب الرمز | فلتر مستوى | التنفيذ |
|---|---|---|---|---|---|---|
| `products` | نعم | نعم | نعم | نعم | لا | خادم |
| `productTypes` | لا | نعم | نعم | نعم | لا | محلي |
| `brands` | نعم | نعم (`slug`) | نعم | نعم (`slug`) | لا | خادم |
| `countries` | لا | نعم | نعم | نعم | لا | محلي |
| `categories` | نعم | نعم (`slug`) | نعم | نعم (`slug`) | نعم | خادم |
| `sizeGroups` | لا | نعم (`code`) | نعم | نعم (`code`) | لا | محلي |
| `sizes` | لا | نعم (`code`) | نعم | نعم (`code`) | لا | محلي — parent `size_group_id` |
| `genders` | لا | نعم | نعم | نعم | لا | محلي |
| `colors` | لا | نعم | نعم | نعم | لا | محلي |
| `units` | لا | لا (`symbol` لا يعد عمود رمز) | نعم | لا | لا | محلي |
| `ageGroups` | لا | لا | نعم | لا | لا | محلي |
| `seasons` | لا | نعم | نعم | نعم | لا | محلي |
| `collections` | لا | نعم | نعم | نعم | لا | محلي |
| `sports` | لا | نعم | نعم | نعم | لا | محلي |
| `tags` | لا | لا (`slug` لا يُعرض كرمز) | نعم | لا | لا | محلي |
| `materials` | لا | نعم | نعم | نعم | لا | محلي |
| `fabricTypes` | لا | نعم | نعم | نعم | لا | محلي |
| `careInstructions` | لا | نعم | نعم | نعم | لا | محلي |

يُقسّم نوع جديد من الخادم تقريباً فوق 300 صف، ويُضبط بقيمة `isServerPaged` وقدراته في `CatalogLookupKind`.

الترتيب من الخادم يتبع collation قاعدة البيانات وقد يختلف عن الترتيب المحلي للعربية والأحرف الكبيرة والصغيرة.

## ما يُغيّر مركزياً

- الشكل والثوابت: `app_entity_picker/` + tokens داخل Core.
- الفلاتر والترتيبات: `LookupFilterPresets` و`LookupSortPresets`.
- الإضافة السريعة: `ProductDetailsQuickAdd.quickAdd` و`QuickCreateKind`.
- النصوص: مفاتيح الترجمة في `catalog_ui_keys.dart` و`basic_keys.dart`.

## مكونات قديمة

- `LookupSinglePicker` و`LookupMultiPicker` و`LookupFilterBar` و`CategorySelectionPicker` و`AppLookupPicker` أزيلت؛ يمنع رجوعها الاختبار.
- `AppQuickCreateDialog` قائم لكنه LEGACY؛ أوصِ بـ @Deprecated في مهمة Core بعد جرد الاستعمال. لا تحذف SearchableDropdown في مواضعه القائمة أو عقود pickers/di الفعالة؛ افحص ProductColorQuickAddCoordinator قبل أي إهمال.

## وصفة إضافة حقل اختيار من ثلاث خطوات

1. أضف النوع إلى `CatalogLookupKind` وحدد `_selectFor` و`_codeColumn` و`_orderFor` والقدرات، وQuick Create والصلاحية والمحرر فقط إن تقررت.
2. أضف `LookupFieldSpec` ثابتاً في `LookupFieldSpecs` وحدد `showFilters/showSort/showCode` عند الحاجة.
3. استخدم `LookupPickerField`؛ لا تنسخ فلاتر الرمز أو معرّفات الفرز خارج الـpresets.

## حالة ترحيل منتقيات تفاصيل المنتج

- حقول اللون المرجعي في محرر اللون ومؤلف التركيبة تستخدم `LocalLookupPickerField`؛ مصدر الألوان وتحديثه يظلان ضمن feature colors.
- حقول التصنيفات في شاشة التفاصيل والمعالج تستخدم `LookupPickerField` و`LookupSinglePickerField`، مع عرض مسار التصنيف الهرمي.
- `sizeGroups` و`sizes` معرفان في `CatalogLookupKind`؛ المقاسات تُفلتر محلياً حسب `size_group_id` وتُعرض عبر قالب الاختيار المشترك. لا تُستخدم أنواع lookup غير مطابقة دلالياً.
- `sizes_selected_group_card.dart` عنصر تفاعلي وليس display-only: يختار مجموعة المقاسات والمقاسات المتاحة. لا تستبدله ببطاقة عرض ثابتة لأن ذلك يحذف وظيفة التحرير.
- لا يُسمح بأي استخدام مباشر لـ`AppEntityPicker<` في Features خارج تنفيذ قالب الكتالوج؛ واجهة CoreEntityPickerField في Core خارج نطاق الحارس؛ يجب أن يبقى اختبار الحارس بلا استثناءات.

## قاعدة الخروج من القالب

البيانات الهرمية والعلاقات المركّبة تستخدم القالب المشترك مع `optionBuilder` أو فلترة الأب عندما يمكن ذلك. لا تُضاف استثناءات لحارس تفاصيل المنتج؛ إذا تعذر تمثيل حالة جديدة، يطلب توسيع عقد Core أولاً.

## التمييز بين منتقي الحقل وشاشة CRUD

فلاتر وترتيب المنتقي من `LookupFieldSpec` و`CatalogLookupKind.capabilities` فقط، بينما فلاتر وترتيب CRUD تبقى في إعدادات شاشة CRUD ولا تنتقل العلامة من أحدهما إلى الآخر.

## جدول الصلاحيات وRLS

| الاستخدام | الصلاحية |
|---|---|
| تعديل عرض علاقة المنتج بالبيانات المرجعية | `catalog.manage` |
| إنشاء/إدارة جداول مرجعية | `masterdata.manage` |

راجع [DATA_MODEL.md](../backend/DATA_MODEL.md) لسياسات RLS والجداول المرجعية.

## الديون المعروفة

- بعض الأرقام التخطيطية في `app_entity_picker/` لا تزال موروثة من التنفيذ السابق ويجب نقلها إلى tokens تدريجياً.
- تتكرر إعدادات CRUD list في أنواع الكتالوج ولا تُشارك كقالب منتقي.
- `sizeGroups` و`sizes` لا يملكان بعد `QuickCreateKind` أو معالجاً في Core؛ لم نربطهما بنوع آخر غير مطابق. يلزم من مالك Core إضافة النوعين وربطهما بمساري إنشاء مجموعة المقاسات والمقاس مع صلاحية `masterdata.manage`.
- بحث الخادم بالعربية لا يطبع العربية مركزياً ولا يحل الترتيب المحلي عكس collation.


## توحيد الاختيار خارج CatalogLookupKind — 2026-12-18

- `CoreEntityPickerField<T>` هو واجهة الاختيار العامة للكيانات خارج قوالب تفاصيل المنتج؛ يدعم single افتراضياً وmulti عند الحاجة، ويمرر options/selected/onChanged والبحث البعيد والفلاتر والفرز والصفحات والإضافة السريعة.
- وحدات الخصائص ومجموعات الخيارات تستخدمان `CoreEntityPickerField<int>` مع إبقاء اختيارات السجل غير النشط ضمن الخيارات عند الحاجة.
- اختيار `SizeSystem` يستخدم مصدر `GetSizeSystemsUseCase` وصفحة 100؛ ولا يُصنّف كـ `sizes` أو `sizeGroups` في `CatalogLookupKind`.
- فلاتر التسعير تستخدم `CoreEntityPickerField<int>` مباشرةً مع `onQueryChanged` للحفاظ على البحث الخادمي.
- `LookupPickerField` و`LookupSinglePickerField` و`LocalLookupPickerField` تبقى القوالب المعتمدة لتفاصيل المنتج؛ لا تستبدلها بمنتقي Core مباشر.
- `SearchableDropdown` يبقى كما هو للحالات القائمة وغير المهاجرة.
