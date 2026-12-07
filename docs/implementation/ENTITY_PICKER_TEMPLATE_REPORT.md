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


## WP4 — الحارس والاتساق والوثيقة

الحالة: **قيد التنفيذ؛ تدقيق الحارس الأولي واختبارات العقود أُضيفت، ولم يُتحقق CI بعد**.

### ما نُفّذ
- استبدال استثناءات المجلدات في `lookup_picker_template_guard_test.dart` بخريطة مسارات دقيقة وأسباب مكتوبة، مع اختبار يمنع بقاء مسار قديم في القائمة بعد زوال استخدام `AppEntityPicker<`.
- أُضيف اختبار عقد يمر على أنواع `CatalogLookupKind` الخمسة عشر ويتحقق من التحويل إلى `QuickCreateKind` وصلاحية `masterdata.manage`.
- أُضيف اختبار لمصدر lookup يثبت وجود عقود select/order/code column والتحويلات الخاصة بـslug وsymbol وsort_order.
- أُضيف مسح أولي لمصادر CRUD بحثاً عن endpoint لكل جدول، مع التحقق من عمود الرمز وsort_order حيث يستخدمه lookup. أي جدول لا يُعثر على مصدره سيظهر صراحةً في فشل الاختبار ليُوثّق كفجوة بدلاً من ادعاء الاتساق.
- تحديث `docs/ui/selection-components.md`: توثيق `LookupSinglePickerField` و`copyWith` و`loadErrorFallbackKey` ووصفة `initialName`، وإزالة `AppChipSelect` من قائمة الحذف المرشحة.

### الملفات
- `test/architecture/lookup_picker_template_guard_test.dart`
- `test/architecture/catalog_lookup_kind_consistency_test.dart` (جديد)
- `docs/ui/selection-components.md`

### ما لم يُتحقق منه
- قائمة الاستثناءات الدقيقة حالياً تتضمن ملفات التصنيفات المعروفة فقط؛ يجب أن يحدد CI أي استخدامات مباشرة إضافية في الألوان والمقاسات والخصائص وsheets حتى تُضاف بمساراتها الدقيقة وأسباب D11.
- لم يُثبت بعد أن جميع CRUD datasources تعرض endpoint حرفياً أو تضم أعمدة الرمز/الترتيب؛ الاختبار سيحدد الملفات غير القابلة للكشف.
- لم يُشغّل CI بعد هذه التغييرات؛ لا أدّعي نجاح التنسيق أو الاختبارات.
- لم يُفتح PR بعد.

تحديث تدقيق WP4 بعد تشغيل الحارس الأولي #5433:
- كشف المسح المباشر هذه المسارات الإضافية: `basic_lookup_field.dart`، `catalog_placement_block.dart`، `wizard_basics_step.dart`، ملفي الألوان `product_color_editor_component_fields.dart` و`product_color_reference_picker.dart`، ملفي المقاسات `sizes_group_picker.dart` و`sizes_selected_group_card.dart`، و`shared/presentation/lookup_picker_field.dart` بوصفه adapter مشتركاً معتمداً.
- أضيفت جميع هذه المسارات إلى خريطة الحارس بأسباب دقيقة؛ مسارا الجنس/الـWizard مؤقتان حتى اكتمال WP3، و`basic_lookup_field.dart` ينتظر تدقيق المستهلكين قبل الحذف. الألوان والمقاسات مؤجلة وفق D11.
- فشل مسح CRUD الأولي لأنه التقط `product_draft_endpoints.dart` (ليس CRUD datasource) عبر endpoint مشترك؛ ضُيّق البحث إلى ملفات `data/datasources` فقط. لم يُتحقق CI من النسخة المصححة بعد.
- التشغيل #5433 سبق دمج WP1، لذلك ظهرت فيه مخالفات الحدود واختبار local lookup من النسخة القديمة؛ لا يُستخدم للحكم على الفرع بعد دمج WP1.

تحديث اختبار اتساق WP4:
- أصبح اختبار الأنواع الـ15 يقارن كل `CatalogLookupKind` مع `QuickCreateKind` المتوقع بالاسم المحدد، ثم يثبت صلاحية `masterdata.manage`.
- جرى فصل فحص `select` و`order` وعمود الرمز إلى أقسام الدوال الفعلية؛ الأنواع السبعة ذات `sort_order` تتحقق من ترتيبها الخاص، والبقية من الترتيب الافتراضي.
- يثبت الاختبار أن `parentId` يقرأ للتصنيفات فقط وأن `sortOrder` يقرأ من `sort_order`; ومسح CRUD محصور بملفات remote datasource بدلاً من endpoint helpers.
- هذه النسخة لم تُشغّل بعد على CI؛ يلزم إعادة بناء WP4 بعد دمج WP2 وWP3 وإزالة المسارات المؤقتة من قائمة الحارس.
