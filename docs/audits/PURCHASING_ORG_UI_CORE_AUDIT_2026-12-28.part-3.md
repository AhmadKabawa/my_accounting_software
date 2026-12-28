### INV-05 — Presentation تعتمد مباشرة على مستودعات Data في المخزون
- **التصنيف:** مخالفة/نقص في حدود Clean Architecture.
- **الأولوية:** عالية.
- **الدليل:**
  - `inventory_page.dart` يستورد `inventory/data/inventory_repository.dart` ويستقبل `InventoryRepository` مباشرة.
  - `transfer_list_page.dart` و`transfer_document_page.dart` يستوردان `transfers/data/transfer_repository.dart`.
  - `count_list_page.dart` يستورد `adjustments/data/count_repository.dart`.
  - هذه المستودعات معرفة كأصناف ملموسة تتعامل مع `IApiClient`/PostgREST؛ لم يظهر عقد Domain مستقل مقابل لكل منها ضمن النطاق المفحوص.
- **المشكلة:** اتجاه الاعتماد من Presentation إلى تفاصيل Data بدلاً من عقد Domain؛ الاختبار والاستبدال يصبحان مرتبطين بتنفيذ الشبكة.
- **المعالجة المقترحة:** إضافة عقود Domain صغيرة حسب مسؤولية المخزون (balances/transfer/count)، وجعل Data implementations تطبقها، وربط DI بالعقود. لا تنشئ abstraction واحدة ضخمة تجمع المخزون كله، ولا تنقل استعلامات PostgREST إلى Domain.

### INV-06 — Transfer Data يعتمد على Count Data مباشرة
- **التصنيف:** اقتران داخلي بين وحدات فرعية / يحتاج قراراً معمارياً.
- **الأولوية:** متوسطة.
- **الدليل:** `transfers/data/transfer_repository.dart` يستورد `adjustments/data/count_repository.dart` ويحتفظ بمصدر الكتالوج منه.
- **المشكلة:** Data الخاصة بالتحويل ترتبط بتنفيذ Data الخاص بالتسويات للحصول على بيانات مرجعية/كتالوج. هذا ليس استيراداً بين ميزتين بحسب جذر `features/<feature>`، لكنه coupling بين وحدتين فرعيتين يجعل تغيير أحدهما يؤثر في الآخر.
- **المعالجة المقترحة:** دراسة عقد Lookup/Inventory catalog مشترك في Domain أو مصدر بيانات مشترك داخل Inventory، مع إبقاء كل مستند مسؤولاً عن دورة حياته. لا تُنشئ طبقة جديدة قبل التأكد من وجود أكثر من مستهلك فعلي.

## 6. مقارنة القوالب والمكونات الصحيحة

| نوع الشاشة | القالب/المكون الصحيح | ما يستخدمه النطاق حالياً |
|---|---|---|
| نظرة وحدة | `AppModuleOverviewTemplate` | Purchasing وOrganization |
| قائمة فواتير الشراء | `CrudListScreen + CrudListConfig + CrudDataSection` | مستخدم |
| محرر فاتورة مركبة | `FormPageTemplate` + Core fields/summary/matrix | مستخدم |
| تفاصيل فاتورة مركبة | تركيب مستند مخصص مع Core states/actions، واستثناء موثق | مستخدم ومسجل |
| قائمة الفروع | `CrudListScreen` | مستخدم |
| تفاصيل الفرع | `DetailPageTemplate + AppPageSection` | مستخدم |
| قوائم مستودعات الفرع/المركزي | `CrudListScreen` لكل نطاق | مستخدم |
| محررات الفرع/المستودع | `EntityEditor + EntityEditorConfig` داخل `showAppFormDialog` | مستخدم |
| قائمة الموظفين | `CrudListScreen` | مستخدم |
| قائمة أرصدة/حركات المخزون | محرك CRUD بقدرات قراءة فقط | مستخدم |
| قائمة التحويلات/التسويات | `CrudListScreen` | مستخدم |
| محرر/تفاصيل التحويل أو الجرد | `FormPageTemplate` / `DetailPageTemplate` مع استثناء مستند مركب عند الحاجة | مسجل ومستخدم |

**القرار:** لا توجد فجوة تبرر إنشاء قالب Core جديد لهذه الصفحات. الفجوات المكتشفة في Inventory وEmployees هي عقود واعتماديات، لا فجوات عرض مشتركة.

## 7. اختلافات توثيقية تحتاج تحديثاً

1. `docs/design/specs/V2_PURCHASE_INVOICES.md`: وصف القائمة لا يطابق المحرك الحالي؛ حدّثه ليعكس `CrudListScreen`.
2. `docs/ui/recipes/hierarchy.md`: قسم Evidence ما زال يصف `OrgScreen` بأنه يستخدم `FormPageTemplate` وبطاقات وتوسيعاً هرمياً. التنفيذ الحالي في `org_screen.dart` يستخدم `CrudListScreen` للفروع، والتفاصيل والمستودعات لها مسارات منفصلة.
3. `docs/design/specs/V2_ORG_REDESIGN.md`: يحتوي على أدلة/فرضيات تصف النسخة السابقة (مثل ملكية Cubit موحدة وتداخل المستودعات داخل بطاقات الفروع). يجب وسم هذه الأجزاء تاريخية أو تحديثها بعد مطابقة التنفيذ الحالي.
4. المصادر الأحدث المتوافقة مع التنفيذ الحالي هي `docs/ui/screen_registry.md` و`docs/ui/screen_type_decision.md` و`docs/ui/enforcement.md`؛ هذه تسجل Org كقائمة CRUD مع تفاصيل وقوائم مستودعات مستقلة.

## 8. الاختبارات والحراسة المعمارية

### ما هو موجود ومفيد
- `test/architecture/feature_imports_test.dart` يفرض عدم الاستيراد بين الميزات إلا عبر ملف Routes، ويمنع Core من استيراد Features.
- `test/architecture/crud_exceptions.dart` يسجل الاستثناءات الدقيقة لمستندات الشراء والتحويل والجرد.
- `test/architecture/crud_screens_use_engine_test.dart` وحارس `screen_registry_test.dart` يفرضان محرك القوائم وتصنيف الشاشات والاستثناءات.
- `docs/ui/enforcement.md` يوثق حراس المكونات الخام والترجمة والتباعد ومحددات القوائم.

### الفجوة التي ظهرت في هذا التدقيق
- اختبار `feature_imports_test.dart` يحرس الحدود بين Features وحدود Core/Features، لكنه لا يفرض اتجاه الطبقات داخل الميزة نفسها (Domain/Data/Presentation).
- نتيجة ذلك، يمكن أن يبقى استيراد `data → presentation` في مستودع Inventory، أو استيراد Presentation لمستودع Data ملموس في Employees/Inventory، دون أن يكون هذا الحارس مصمماً لاكتشافه.
- `ARCHITECTURE_RULES.md` يحدد القاعدة البشرية `Data لا يستورد Presentation`، لكن لا يظهر في الحراس التي تمت مراجعتها اختبار عام مماثل يفحص طبقات كل Feature.

**الاقتراح:** إضافة حارس طبقات مستقل لاحقاً، بعد حصر الاستثناءات القائمة:
- Domain لا يستورد Presentation أو Flutter أو Dio أو Data.
- Data لا يستورد Presentation.
- Presentation لا يستورد Data مباشرة؛ تعتمد على Domain contracts.
- DI/composition root هو موضع ربط التنفيذ بالعقد.
- يختبر الحارس نفسه بأمثلة إيجابية وسلبية، ولا يكتفي ببحث نصي ضيق عن imports ذات مسار واحد.

هذا اقتراح لا تنفيذ؛ لا تضف استثناءات للمخالفات الحالية قبل اعتماد خطة الإصلاح.

## 9. الأولويات المقترحة

| الأولوية | البند | السبب |
|---|---|---|
| عالية | INV-04 إصلاح Data → Presentation في Transfer/Count | مخالفة مباشرة لقاعدة الطبقات |
| عالية | INV-05 عقود Domain لمستودعات Inventory وحقنها عبر DI | عكس اتجاه الاعتماد |
| عالية | ORG-05 فصل عقد EmployeesRepository عن Data | Presentation تعتمد على تنفيذ الشبكة مباشرة |
| متوسطة | INV-06 فك اعتماد Transfer Data على Count Data | تقليل الاقتران بين الوحدات الفرعية |
| متوسطة | PCH-02 تحديث مواصفة فواتير الشراء | منع توجيه أعمال لاحقة إلى قالب قديم |
| متوسطة | تحديث وثائق Org القديمة | إزالة وصف متعارض مع التنفيذ الحالي |
| لاحقة | إضافة حارس آلي لحدود الطبقات | منع تكرار المخالفات |

## 10. ما لم يتم التحقق منه

- لم يتم تشغيل التطبيق أو فتح الصفحات في المتصفح؛ لذلك لا يوجد حكم على جودة التباعد النهائي أو overflow أو سلوك لوحة المفاتيح/اللمس في runtime.
- لم يتم تشغيل `flutter analyze` أو اختبارات الوحدات/الودجت/المعمارية أو CI.
- لم يتم اختبار طلبات REST أو RPC أو RLS أو الصلاحيات الفعلية في Supabase.
- لم يتم تأكيد نجاح إنشاء فاتورة أو ترحيلها أو أثرها المحاسبي/المخزني على قاعدة حية.
- لم يتم التحقق من الأداء أو عدد الطلبات الفعلي أثناء التفاعل.

## 11. قرار التدقيق

- **لا تنشئ Core template جديداً** للمشتريات أو الهيكل أو مستندات التحويل والجرد؛ الأنواع الحالية لها قوالب مناسبة.
- حافظ على قائمة الشراء ومحركات قوائم الفروع/المستودعات/الموظفين والمخزون على `CrudListScreen`.
- حافظ على محرر الكيان في Organization على `EntityEditor`، وعلى مستندات الشراء/التحويل/الجرد كعمليات مركبة.
- أصلح حدود Data/Domain/Presentation في Inventory وEmployees قبل توسيع الميزات أو إعادة استخدام المستودعات.
- حدّث الوثائق القديمة لتصف الكود الحالي بدقة.
- هذا التقرير توثيقي فقط؛ لا يوجد PR أو دمج أو ادعاء نجاح CI ضمن هذه المهمة.
