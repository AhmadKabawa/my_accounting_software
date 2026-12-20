# تقرير مراجعة شاشات الكتالوج — Phase B

## 1. بيانات التنفيذ

- الفرع: `feat/catalog-stream-2`
- فرع الأساس: `feat/product-page-completion`
- Base SHA: `f0204778fccee2936d7beab5e876a1e391660fa6`
- Final SHA (code/test) لمرحلة B: `440d2b3d2103ad5b8b85a4ab162d61349a19ae39`. تشغيل CI على هذا SHA [#5629](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/47983504936) انتهى بالإلغاء؛ لا يوجد CI أخضر نهائي لمرحلة B. تشغيل CI الأحدث المتاح [#47987107786](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/47987107786) على SHA `678b3c1c8a3221710481bc042462651a16cf297e` انتهى بالفشل؛ أُصلحت مشكلة الاختبار المملوكة لهذا المسار بعده، لكن يلزم CI جديد على HEAD النهائي.
- Draft PR: https://github.com/AhmadKabawa/my_accounting_software/pull/125
- التاريخ: 2026-12-08
- حدود التحقق: لا توجد بيئة Flutter محلية. لا يُعلن أي اختبار DONE قبل CI أخضر على SHA النهائي.

## 2. جرد الشاشات

راجعت شجرة الملفات على Base SHA. جميع الشاشات التالية موجودة خارج `products/details`، وتستخدم `CrudListScreen` أو تكوين `CrudListConfig` المشترك؛ الاستثناءات هي شاشات متخصصة لكنها ما زالت تدخل عبر نفس تكوين Core:

| الشاشة | شاشة/نقطة الدخول | المحرر | initialName | الاختبار المرئي |
|---|---|---|---|---|
| الوحدات | `units/presentation/pages/units_screen.dart` | `UnitEditorDialog` | موجود | ضمن اختبار QuickCreate المشترك |
| أنواع المنتجات | `product_types/presentation/pages/product_types_screen.dart` | `ProductTypeEditorDialog` | موجود | اختبارات الشاشة والمحرر موجودة |
| التصنيفات | `categories/presentation/categories_list_page.dart` | `CategoryEditorDialog` عبر محرر Core | موجود | اختبارات الشاشة وCubit موجودة؛ لا اختبار مخصص initialName مثبت |
| الماركات | `brands/presentation/pages/brands_screen.dart` | `BrandEditorDialog` | موجود | اختبار المحرر والشاشة موجود |
| الألوان | `colors/presentation/pages/colors_screen.dart` | `ColorEditorDialog` | موجود | اختبار المحرر والشاشة موجود |
| المقاسات | `size_systems/sizes/presentation/pages/sizes_screen.dart` | `SizeEditorDialog` | أضيف في هذا الفرع | أضيف `size_editor_initial_name_test.dart`؛ CI مطلوب
| الفئات العمرية | `age_groups/presentation/pages/age_groups_screen.dart` | `AgeGroupEditorDialog` | موجود | ضمن اختبار QuickCreate المشترك |
| المواسم | `seasons/presentation/pages/seasons_screen.dart` | `SeasonEditorDialog` | موجود | ضمن اختبار QuickCreate المشترك |
| المجموعات | `collections/presentation/pages/collections_screen.dart` | `CollectionEditorDialog` | موجود | ضمن اختبار QuickCreate المشترك |
| الرياضات | `sports/presentation/pages/sports_screen.dart` | `SportEditorDialog` | موجود | اختبار المحرر وقائمة الإعدادات موجود |
| الوسوم | `tags/presentation/pages/tags_screen.dart` | `TagEditorDialog` | موجود | اختبار المحرر وقائمة الإعدادات موجود |
| الخامات | `materials/presentation/pages/materials_screen.dart` | `MaterialEditorDialog` | موجود | ضمن اختبار QuickCreate المشترك |
| أنواع الأقمشة | `fabric_types/presentation/pages/fabric_types_screen.dart` | `FabricTypeEditorDialog` | موجود | ضمن اختبار QuickCreate المشترك |
| تعليمات العناية | `care_instructions/presentation/pages/care_instructions_screen.dart` | `CareInstructionEditorDialog` | موجود | ضمن اختبار QuickCreate المشترك |
| البلدان | `countries/presentation/countries_screen.dart` | `CountryEditorDialog` | موجود | ضمن اختبار QuickCreate المشترك |
| الأجناس | `genders/presentation/pages/genders_screen.dart` | `GenderEditorDialog` | موجود | ضمن اختبار QuickCreate المشترك |

## 3. نتائج المطابقة

| البند | الحالة | الدليل/الملاحظة |
|---|---|---|
| نمط CRUD المشترك | PARTIAL | الشاشات الـ16 تستخدم `CrudListScreen` / `CrudListConfig`؛ لم يُنفذ تشغيل Flutter على هذا الفرع بعد |
| محررات Core | PARTIAL | Launchers المفحوصة تستخدم `showAppFormDialog` وتستضيف `CrudEditorDialog` للمحتوى؛ لم يكتمل جرد كل المحررات ولا تحقق CI
| Quick-add / initialName | PARTIAL | تسعة اختبارات Widget موجودة في `quick_create_initial_name_widget_test.dart` (Country, Gender, Unit, AgeGroup, Season, Collection, Material, FabricType, CareInstruction). Category يقبل `initialName`؛ أضيف دعم واختبار Size في هذا الفرع
| حالات التحميل والخطأ والفراغ | PARTIAL | `CrudListScreen` يربط حالات التحميل والخطأ وإعادة المحاولة وحالة الفراغ؛ يلزم إثبات سلوك كل شاشة عبر CI |
| الأيقونات | PARTIAL | تكوينات عديدة تستخدم `AppIcons`؛ لم يكتمل تدقيق كل renderer |
| Toast / effects | PARTIAL | تدفق effects موجود في تكوينات الشاشات؛ يلزم تشغيل الاختبارات للتحقق |
| الصلاحيات | PARTIAL — تعارض مواصفة | أغلب تكوينات الكتالوج تستخدم `Permissions.masterData.manage`. CAT-07 وRLS الموثقان يفرضان `masterdata.manage` على كيانات Master Data، بينما تعليمات هذه المهمة تطلب `catalog.manage`. تغيير الحارس وحده سيخلق عدم تطابق بين UX وRLS؛ لم أغيّر الصلاحية دون مواءمة سياسة قاعدة البيانات |
| الأرشفة/الاستعادة | PARTIAL | توجد مسارات تفعيل/إيقاف وحذف مشروط في بعض التكوينات؛ يلزم حصر كل الأفعال مقابل شرط «أرشفة واستعادة فقط» قبل تغيير سلوك البيانات |
| تدقيق حذف الشاشات | DONE | لم يُحذف أي ملف أو صنف؛ لم تظهر حاجة لحذف شاشة |

## 4. القرارات R30–R32

- **R30 — نمط CRUD:** تعتمد شاشات الكتالوج نمط `CrudListScreen` و`CrudListConfig` الموجود؛ لا يعاد بناء قوائم مستقلة.
- **R31 — الصلاحيات:** القراءة متاحة للمستخدم المصادق عليه. لا يُبدّل `masterdata.manage` إلى `catalog.manage` على كيانات Master Data قبل مواءمة RLS/السياسات؛ هذا تعارض بين تعليمات المهمة ومواصفة CAT-07/سياسات القاعدة، وليس مجرد اختلاف واجهة.
- **R32 — فجوة Core:** تُستخدم طبقة `showAppFormDialog` الحالية مع `CrudEditorDialog`؛ لا ينشأ مكوّن Core جديد من هذا المسار.

## 5. مراجعات ومراجع

- لم أعثر في شجرة `docs/` على تقرير مستقل مؤرخ 2026-11-28 بعنوان مراجعة شاشات الكتالوج.
- المرجع المتاح: `docs/archive/reports/fix-scope-1-catalog-review_PROGRESS.md`، وفيه توثيق CAT-07/الأنواع/الاستجابة، مع CI سابق لا يشمل مجموعة Flutter كاملة.
- `docs/design/specs/CAT-07_categories.md` يوثق صراحة قراءة مفتوحة وكتابة `masterdata.manage` للتصنيفات.

## 6. Pending migrations

- لا توجد ترحيلات مطلوبة أو أُنشئت في Phase B.

## 7. Requests for other streams

1. مواءمة عقد صلاحيات شاشات Master Data: هل يبقى `masterdata.manage` المتوافق مع RLS، أم تُعدّل سياسات الجداول لتقبل `catalog.manage`؟ لا يُنفذ تغيير UI منفرداً.
2. استكمال تدقيق initialName واختباراته للمحررات التي لا يغطيها الاختبار المشترك.

## 8. الفجوات المعروفة

- أضيف `initialName` الاختياري إلى `SizeEditorDialog` ومرره launcher إلى الحقل بعد trim؛ أضيف اختبار Widget مخصص.
- CI على SHA `68e78434c6aca200d86981100ace2cff50e09bda` كشف خطأ compile في الاختبار (`TestFlutterView.setPhysicalSize` و`setDevicePixelRatio` غير معرفتين). أصلح في `440d2b3` باستخدام setters وreset APIs على `tester.view`؛ تشغيل CI لهذا SHA أُلغي قبل اكتماله.
- لا يوجد تنفيذ `dart format` أو `flutter analyze` أو `flutter test` محلياً.
- لا تصنيف DONE لأي سلوك يتطلب تشغيل CI على SHA النهائي.
- لم يُجرَ تحقق Supabase/PostgREST أو Runtime.


## 9. تحديث تحقق CI

- فشل التشغيل #47987107786 على SHA `678b3c1` بسبب أخطاء Analyze/compile في اختبار وصف المنتج؛ صُححت في commits `2b5f0386d566db5a3e3d00ad390b297bdb195d5b` و`825b293d747eff57252846d941466c08a2dba65d`.
- إخفاقات الاختبارات المتبقية في التشغيل القديم تخص Core وملفات تفاصيل Basic/Colors المملوكة لمسارات أخرى، ولا تُعد إصلاحات Phase B. لم تُعدل هذه الملفات.
- لم يصل CI جديد يغطي HEAD النهائي بعد إصلاحات الاختبار؛ لذلك لا يوجد إعلان نجاح.
