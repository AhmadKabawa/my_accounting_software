# تدقيق المخزون — Inventory UI / Core / Architecture

- المستودع: AhmadKabawa/my_accounting_software
- الفرع: docs/audit-pricing-parties-2026-12-27
- التاريخ: 2026-12-28
- المنهج: قراءة مصدرية من الفرع، دون تشغيل أو تعديل التطبيق.
- التغطية: L1/L2 لعينة الأرصدة والحركات والتحويلات والجرد وإعادة الطلب؛ ليست L3 كاملة.
- يكمل تقرير PURCHASING_ORG_UI_CORE_AUDIT والتقرير الأسبوعي؛ ملاحظة منتقي التحويلات السابقة أعيد ربطها بالمخزون، لا تُحسب اكتشافاً جديداً.
- مؤكد = ظاهر في المصدر أو موثق صراحة؛ خطر = أثر يحتاج اختباراً؛ مقترح = قرار يحتاج اعتماداً.

## 1. الخلاصة التنفيذية

قوائم المخزون وإعادة الطلب تستفيد من CrudListScreen/CrudListConfig وListQueryStats وCoreEntityPickerField. الفجوات الأهم ليست غياب Core، بل التحميل المسبق للكتالوج، تكرار طلبات الإحصاءات، سلامة نطاق المستودعات في عقد إعادة الطلب، واتساق محررات المستندات. لا ينبغي توحيد المستندات المركبة قسراً مع CRUD.

## 2. جرد التدفقات

| التدفق | المصدر المقروء | حدود التغطية |
|---|---|---|
| الأرصدة والمنخفض والعابر | inventory_page.dart، inventory_cubit.dart، inventory_list_config.dart، inventory_counts.dart، inventory_repository.dart | UI/query/lookup/count |
| سجل حركة variant | الملفات السابقة وinventory_routes.dart | summary/cost fetch؛ تفاصيل العرض غير مكتملة |
| التحويلات | transfer_editor_page.dart، inventory_routes.dart | محرر المصدر والوجهة والمنتجات والمسح والحفظ؛ lifecycle backend غير مفحوص |
| الجرد والتسويات | count_editor_page.dart، count_catalog_fields.dart، inventory_routes.dart | حراسة المغادرة والعد والحفظ والترحيل؛ Cubit/SQL غير مفحوصين |
| إعادة الطلب | reorder_list_config.dart، reorder_cubit.dart، reorder_repository.dart | الفلاتر والتحرير والنسخ والحفظ والاقتراح الشرائي |
| Backend | docs/backend/applied_migrations/2026-12-28/reports/56_reorder_levels.md | عقد موثق؛ ليس فحصاً حياً |

## 3. سجل المشاكل

| المعرف | الأولوية | المشكلة | الحالة |
|---|---|---|---|
| INV-01 | P1 | تحميل كل المنتجات والـvariants والألوان والمقاسات قبل عرض الأرصدة | مؤكد |
| INV-02 | P1 | تكرار استعلام low count بين القائمة والإحصاءات | مؤكد بنيوياً؛ الأثر يحتاج قياساً |
| INV-03 | P1 | صلاحيات كتابة حدود الطلب على مستوى المستودع غير محمية في RLS الحالي بحسب العقد | موثق؛ الحالة الحية غير متحققة |
| INV-04 | P1 | 56b مطبّق ومختبر SQL على مشروع الاختبار | تحقق REST/JWT والـrollback في بيئة معزولة ما زال مفتوحاً |
| INV-05 | P1 | منتقي المنتجات المحلي في التحويلات والجرد | مؤكد؛ التحويلات سبق توثيقها |
| INV-06 | P2 | اختلاف حراسة المغادرة وتركيب المحررات | مؤكد بنيوياً؛ أثر UX غير مختبر |
| INV-07 | P1 | حفظ إعادة الطلب متعدد الطلبات وغير ذري | مؤكد؛ توجد معالجة جزئية جيدة |
| INV-08 | P2 | جلب كامل مستويات المصدر والهدف عند معاينة النسخ | مؤكد؛ الأداء غير مقاس |
| INV-09 | P2 | فشل summary أو costs يحول سجل الحركة كله إلى خطأ | مؤكد |
| INV-10 | P2 | أربع استعلامات مستقلة لإحصاءات إعادة الطلب | مؤكد؛ تكلفة تحتاج قياساً |
| INV-11 | P2 | إعادة إنشاء قائمة المخزون عند تغير AccessState | خطر فقد سياق/طلبات زائدة |

## 4. تفاصيل الأدلة والحلول ومعايير القبول

### INV-01 — التحميل المسبق للكتالوج
InventoryPage ينتظر FutureBuilder لنتيجة lookups قبل إنشاء CrudListScreen. InventoryRepository.lookups يجلب products ثم product_variants ثم product_colors ثم sizes باستخدام _all بصفحات 100. حتى سجل variant يمر بهذا المدخل. الفلاتر تبني خيارات محلية من options.products وoptions.variants. حجم البيانات والزمن الفعلي غير مقاسين.
**المقترح:** فصل بيانات الصف الأساسية عن منتقيات البحث، واستخدام lookup مرقّم من السيرفر، وعقد يعيد أسماء الهوية المطلوبة لسجل variant دون تحميل الكتالوج كله. مراجعة Core picker أولاً.
**القبول:** فتح الأرصدة وسجل variant في كتالوج كبير دون تنزيل كامل الكتالوج؛ البحث عن SKU/اسم وإظهار الاختيار السابق بدقة؛ قياس الطلبات والبايتات.

### INV-02 — تكرار العد
InventoryCubit.fetch يستدعي read إضافياً للمنخفض عند tab غير low؛ counts يطلب low وtransit عبر Future.wait. inventory_counts.dart يربط counts بـListQueryStats، بينما inventory_list_config.dart يعرض lowCount في AppTabs. توجد مساران لنفس المؤشر، وقد تختلف لحظة تحديثهما.
**المقترح:** مصدر واحد لإحصاءات الاستعلام مع مفتاح scope/filter، أو عقد aggregate بعد القياس. الحفاظ على null عند عدم توفر count دقيق.
**القبول:** اختبار عد الطلبات عند الفتح والبحث والتبديل؛ لا اختلاف بين بطاقة low وتبويب low لنفس snapshot.

### INV-03 — حدود صلاحية الكتابة
وثيقة 56_reorder_levels.md تنص صراحة على أن catalog.manage write RLS الموجود لا يقيّد المستودعات وأن client scope ليس حاجزاً أمنياً. ReorderRepository.upsert/delete يفحصان scope.writes محلياً. لا دليل في هذا التدقيق على استغلال فعلي أو حالة الإنتاج.
**المقترح:** migration منفصل معتمد لتقييد الكتابة في قاعدة البيانات، بعد تحليل أثره على بقية محررات الكتالوج.
**القبول:** JWT لدور مسموح في مستودع A يُرفض عند POST/DELETE مباشر على B، مع نجاح A واختبارات regression للمحررات الأخرى. أولوية اعتماد أمنية قبل الإنتاج.

### INV-04 — نشر عقد إعادة الطلب
56b مسجل في مشروع الاختبار ويضيف v_reorder_levels مع إبقاء v_low_stock دون تغيير. ReorderRepository.list يعتمد على هذا الـview. النسخة الأصلية المستبدلة لـv_low_stock بقيت مرجعاً غير مطبق؛ REST/JWT غير متحقق.
**المقترح:** استكمال مصفوفة البيئة/commit/migration/ACL/schema reload/REST؛ لا إعادة تطبيق للترحيل المسجل.
**القبول:** تحقق موثق من view وRLS وgrants وحالات missing balance/no limit وJWT فارغ، مع rehearsal للـrollback. لا تطبيق SQL ضمن هذا التقرير.

### INV-05 — منتقيات المستندات
TransferEditorPage يبني خيارات من editor.catalog.products.entries؛ CountCatalogFields يفعل الشيء نفسه للمنتجات والتصنيفات. استعمال CoreEntityPickerField جيد، لكن مصدر الخيارات محلي بالكامل بالنسبة للكتالوج المتاح للمحرر. لم تُقرأ طريقة تحميل editor.catalog هنا.
**المقترح:** منتقي بحث server-side مشترك، مع إبقاء matrix والباركود وسياق المستودع والـvariant.
**القبول:** البحث والمسح وإضافة سطر في كتالوج كبير دون بناء جميع الخيارات، واختبار تغيير المستودع أثناء البحث.

### INV-06 — توحيد دورة حياة المحرر
TransferEditorPage يستخدم FormPageTemplate وdirty/saving و_leave محلياً. CountEditorPage يركب AppPageHeader/AppPageBody وPopScope ويسجل UnsavedChangesGuard ويستخدم fallback branchIndex 9. لا يمكن الجزم بأن التحويلات بلا guard لأن القالب قد يوفره.
**المقترح:** مراجعة FormPageTemplate ووصفة composite_document ثم توحيد dirty/busy/scanning/uncertain/confirm؛ إزالة fallback العددي فقط إذا توفر سياق route موثوق.
**القبول:** اختبار زر الرجوع والتنقل الجانبي وتغيير الفرع وإغلاق المسودة في كلا المحررين؛ تأكيد واحد وعدم فقد بيانات أو مغادرة أثناء حفظ غير محسوم.

### INV-07 — الحفظ الجزئي
ReorderCubit.save يرسل upsert ثم DELETE بدفعات 100. عند نجاح جزء يزيله من draft ويعرض partial عند فشل الباقي. هذا سلوك موثق في العقد وليس خطأ مخفياً، لكنه لا يضمن all-or-nothing. انقطاع الاتصال بعد تنفيذ طلب وقبل الرد يحتاج تحققاً.
**المقترح:** الحفاظ على معالجة الجزء الناجح، وإظهار عدد المحفوظ والمتبقي وإعادة المحاولة. إذا اشترط العمل ذرية العملية فاعتماد RPC transaction منفصل؛ لا تغيير للعقد دون موافقة.
**القبول:** فشل الدفعة الثانية بعد نجاح الأولى، timeout بعد commit، تغير الصلاحيات أثناء الحفظ؛ لا رسالة نجاح كامل خاطئة ولا فقد للتعديلات المعلقة.

### INV-08 — معاينة نسخ حدود الطلب
copyPreview يجلب stored(source) وstored(target) بالتوازي؛ stored يستخدم _all لكل المستويات. توجد حماية من تغير scope/target/dirty بعد الرد، وهي جيدة.
**المقترح:** قياس الذاكرة والوقت أولاً؛ عند الحاجة preview server-side أو pagination مع snapshot ثابت، وتأكيد واضح لوضع replace.
**القبول:** تطابق المعاينة والتنفيذ عند آلاف المستويات، وعدم حذف إعدادات غير معروضة دون تأكيد.

### INV-09 — سجل الحركة
InventoryCubit.fetch يقرأ الصفحة ثم summary ثم costs إذا كانت canSeeCosts. فشل summary أو costs يعيد Left بدلاً من نتيجة الصفحة الناجحة. البيانات الأساسية تعتمد بذلك على نجاح بيانات إضافية.
**المقترح:** فصل حالات البيانات الإضافية مع إخفاء التكلفة عند عدم الصلاحية؛ عدم تحويل خطأ التكلفة إلى صفر.
**القبول:** عند فشل تكلفة/summary تبقى الحركات المصرح بها قابلة للعرض مع خطأ موضعي وإعادة محاولة؛ اختبار سحب الصلاحية أثناء الطلب.

### INV-10 — إحصاءات إعادة الطلب
ReorderCubit.stats ينفذ أربعة count queries للconfigured/low/exhausted/missing، كل منها pageSize 1. ListQueryStats يستعمل مفتاح query بدون status. هذه بنية معقولة للأحجام الصغيرة ولا يوجد قياس يثبت بطأها.
**المقترح:** قياس الاستعلامات ثم aggregate واحد إذا كانت الكلفة مؤثرة، مع نفس الفلاتر والصلاحيات. لا جمع للفئات المتداخلة باعتبارها إجمالياً.
**القبول:** تطابق كل مؤشر مع فلتره وعدم إعادة العد عند تغييرات عرض غير مؤثرة.

### INV-11 — دورة حياة AccessState
InventoryPage يستخدم BlocBuilder دون buildWhen ظاهر وValueKey(state) لـ_InventoryList. تغير قيمة المفتاح قد يعيد إنشاء القائمة وFuture lookups. لم تُقرأ مساواة AccessState ولا كل انتقالاتها؛ لذلك الأثر محتمل فقط.
**المقترح:** مفتاح سياق ثابت مبني على هوية المستخدم والنطاق والصلاحيات المؤثرة؛ الحفاظ على منع ظهور بيانات النطاق القديم.
**القبول:** تغير غير مؤثر لا يعيد تنزيل lookups؛ تغير مستودع/فرع/صلاحية يمسح البيانات غير المصرح بها فوراً.

## 5. نقاط إيجابية يجب الحفاظ عليها

- CrudListScreen وCrudListConfig وListQueryStats وAppTabs وCoreEntityPickerField؛ عدم بناء قائمة موازية خارج Core.
- الترقيم والفرز server-side للأرصدة مع tie-break ثابت.
- تحقق snapshot في InventoryCubit وReorderCubit، وإلغاء طلب list السابق عبر CancelToken في ReorderCubit.
- منع إظهار تكلفة الحركات دون canSeeCosts في مسار fetch المقروء.
- فصل صلاحيات القراءة والكتابة والشراء في إعادة الطلب، مع منع اقتراح شراء عند dirty أو مستودع DAMAGED/RETURNS أو غياب costs.view.
- حفظ التعديلات الفاشلة في draft بعد نجاح جزئي.
- حراسة الجرد عند المغادرة، وتأكيد الترحيل وإسقاط السطور غير المعدودة، واستخدام AppScanInput.
- لا تعني هذه النقاط شهادة أمنية أو محاسبية تشغيلية.

## 6. خطة التنفيذ المقترحة

1. INV-03 وINV-04: اعتماد وفحص عقد Backend والأدوار قبل الجاهزية.
2. INV-01 وINV-05: عقد lookup موحد مع Core دون كسر matrix أو الباركود.
3. INV-02 وINV-10 وINV-11: قياس الطلبات وتوحيد الإحصاءات وسياق الوصول.
4. INV-07 وINV-08: اختبار الفشل الجزئي والنسخ واسع النطاق.
5. INV-06 وINV-09: توحيد دورة حياة المستندات وحالات الخطأ الجزئية.
6. اختبار تكامل التحويل (إرسال/استلام/إلغاء) والجرد (عد/ترحيل/عكس) والأثر المخزني والمحاسبي قبل اعتماد الجاهزية؛ هذه اختبارات مقترحة وليست نتائج.

## 7. المصادر وحدود التغطية

المسارات التالية مقروءة على الفرع نفسه:
- [Inventory page](../../lib/app/features/inventory/presentation/inventory_page.dart)
- [Inventory cubit](../../lib/app/features/inventory/presentation/inventory_cubit.dart)
- [Inventory config](../../lib/app/features/inventory/presentation/inventory_list_config.dart)
- [Inventory counts](../../lib/app/features/inventory/presentation/sections/inventory_counts.dart)
- [Inventory repository](../../lib/app/features/inventory/data/inventory_repository.dart)
- [Inventory routes](../../lib/app/features/inventory/presentation/routing/inventory_routes.dart)
- [Transfer editor](../../lib/app/features/inventory/transfers/presentation/transfer_editor_page.dart)
- [Count editor](../../lib/app/features/inventory/adjustments/presentation/count_editor_page.dart)
- [Count catalog](../../lib/app/features/inventory/adjustments/presentation/count_catalog_fields.dart)
- [Reorder config](../../lib/app/features/inventory/reorder_levels/presentation/reorder_list_config.dart)
- [Reorder cubit](../../lib/app/features/inventory/reorder_levels/presentation/reorder_cubit.dart)
- [Reorder repository](../../lib/app/features/inventory/reorder_levels/data/reorder_repository.dart)
- [Migration 56 contract](../backend/applied_migrations/2026-12-28/reports/56_reorder_levels.md)
- تقارير السياق: [Purchasing/Organization](PURCHASING_ORG_UI_CORE_AUDIT_2026-12-28.md)، [Weekly](WEEKLY_UI_CORE_SKILLS_AUDIT_2026-12-28.md).

لم تُفحص جميع ملفات detail/list/editor cubits/repositories للتحويل والجرد، ولا matrix/scan internals أو route registry/guards كاملة أو SQL/RLS الفعلي أو الاختبارات. لم يُشغّل Flutter أو CI أو backend ولم يُجرَ فحص بصري أو قياس أداء. الأولويات مقترحة، ولا P0 مثبت من فحص حي. التقرير توثيق فقط ولا يغير الكود أو قاعدة البيانات أو التقارير السابقة.


**تحديث مزامنة الباك إند 2026-12-28:** 54 و60 و56b مطبقة ومختبرة SQL؛ REST/JWT غير متحقق. 56b إضافة v_reorder_levels فقط، لم يغير v_low_stock. تقييد كتابة مستويات الطلب بالفرع وتقييد قراءة تكلفة الجرد ما زالا طلبين مستقلين. [دليل التطبيق والتحقق](../backend/MIGRATION_VERIFICATION_2026-12-28.md).
