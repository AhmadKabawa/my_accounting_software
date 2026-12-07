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
