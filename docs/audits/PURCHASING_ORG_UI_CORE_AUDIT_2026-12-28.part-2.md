## 4. الخلاصة التنفيذية

| المجال | التقييم الساكن |
|---|---|
| Purchasing UI/Core | جيد إجمالاً؛ القائمة والمحرر يعتمدان البنية المشتركة، وتفاصيل الفاتورة استثناء مستند مركب مسجل |
| Purchasing Clean Architecture | جيد؛ عقد Repository في Domain وتنفيذ Data وRemote DataSource |
| Organization UI/Core | جيد جداً في الفروع والمستودعات؛ القوائم تستخدم المحرك والتفاصيل قالب التفاصيل والمحررات EntityEditor |
| Organization — Employees | القائمة تستخدم المحرك، لكن Presentation تعتمد مباشرة على concrete repository داخل Data |
| Inventory UI/Core (حدودي) | القوائم تستخدم CrudListScreen؛ المستندات المركبة لها استثناءات مسجلة ومفهومة |
| Inventory Clean Architecture | توجد مخالفات مؤكدة في اتجاه الاعتماد Data → Presentation، إضافة إلى اعتماد Presentation على مستودعات Data مباشرة |
| توثيق القوالب | توجد وثائق مواصفات/وصفات لم تواكب تنفيذ Org/Purchasing الحالي؛ يلزم تحديثها حتى لا تعطي أمثلة قديمة |

لا أرى مبرراً لإنشاء قالب Core جديد لهذه الوحدات. المكونات الموجودة تغطي أنواع الصفحات الحالية. الأولوية هي إصلاح حدود الطبقات وتحديث الوثائق المتأخرة، لا بناء بدائل للـ CRUD أو محرر المستند.

## 5. النتائج التفصيلية

### PCH-01 — قائمة فواتير الشراء تستخدم محرك CRUD الصحيح
- **التصنيف:** اختلاف مبرر / تنفيذ مطابق.
- **الأولوية:** لا إجراء.
- **الدليل:**
  - `purchase_invoices_screen.dart` ينشئ `CrudListScreen` ويستخدم `purchaseInvoicesListConfig`.
  - `purchase_invoices_list_config.dart` يعرّف `CrudListConfig` و`CrudDataSection`، ويضبط البحث والفرز والفلاتر والإحصاءات والجدول والبطاقات والروابط.
  - القائمة تفحص صلاحية `purchasing.view` ونطاق الفروع القابلة للعرض قبل عرض البيانات.
- **النتيجة:** هذا هو النمط المطلوب في `AGENTS.md` و`screen_type_decision.md`. لا تستبدله بـ `ListPageTemplate` أو `AppDataView` مباشرة.

### PCH-02 — مواصفة فواتير الشراء تصف نمط قائمة قديماً
- **التصنيف:** اختلاف توثيقي مؤكد، وليس مخالفة في التنفيذ.
- **الأولوية:** متوسطة.
- **الدليل:** قسم 9–12 في `docs/design/specs/V2_PURCHASE_INVOICES.md` يصف القائمة عبر `ListPageTemplate` و`AppDataView` و`FilterBar`، بينما التنفيذ الحالي في `purchase_invoices_screen.dart` و`purchase_invoices_list_config.dart` يستخدم `CrudListScreen` و`CrudListConfig` و`CrudDataSection`.
- **المعالجة المقترحة:** تحديث المواصفة لتوثيق محرك CRUD الحالي، وبيان أن Core يملك دورة البحث/الحالات/الترقيم/العرض، بينما تبقى حقول الاستعلام والعقد والفلاتر في الميزة. لا تغيّر التنفيذ لمجرد مطابقة وصف قديم.

### PCH-03 — محرر الفاتورة يستعمل قالب النموذج ومكونات Core
- **التصنيف:** تنفيذ مطابق مع تركيب خاص بالمستند.
- **الأولوية:** لا إجراء بنيوي.
- **الدليل:**
  - `purchase_invoice_form_screen.dart` يستخدم `FormPageTemplate` ويملك حالة المحرر عبر `PurchaseInvoiceFormCubit`.
  - `purchase_form_header.dart` يستخدم مكونات مثل `CoreEntityPickerField` و`AppDatePickerField` و`AppMoneyInput` و`AppFxRateField`، ويقيد المستودعات حسب الفرع والصلاحيات.
  - `purchase_form_lines.dart` يستخدم `AppCollapsible` و`AppEmptyState` و`StickySummaryBar`، ويستدعي تدفق إدخال بند منفصلاً ضمن المستند.
- **النتيجة:** لا تحوّل الفاتورة إلى EntityEditor عام؛ فهي مستند مركب له رأس وبنود ومجموع ودورة مسودة/ترحيل. المطلوب إعادة استخدام Core في الحقول والحالات والإجراءات، لا فرض محرر CRUD عليها.

### PCH-04 — تفاصيل الفاتورة استثناء مستند مركب مسجل
- **التصنيف:** اختلاف مبرر.
- **الأولوية:** لا إجراء لإجبارها على قالب CRUD.
- **الدليل:**
  - `purchase_invoice_details_screen.dart` يعرض قراءة المستند وإجراءات المسودة والترحيل ضمن حالة واحدة.
  - `test/architecture/crud_exceptions.dart` يسجل المسار نفسه من نوع `compositeDocument` ويذكر أن القائمة مستقلة وتستخدم المحرك.
- **النتيجة:** لا تُعامل تفاصيل الفاتورة كصفحة CRUD تقليدية؛ يجب أن تظل حالة المستند وأفعاله المحكومة جزءاً من التصميم. يمكن دراسة ترحيل الإطار إلى `DetailPageTemplate` فقط إذا لم يضعف عرض الرأس والبنود والإجراءات، وليس كشرط شكلي.

### PCH-05 — فصل Domain/Data في المشتريات جيد
- **التصنيف:** تنفيذ مطابق.
- **الأولوية:** لا إجراء.
- **الدليل:**
  - `domain/purchase_invoices_repository.dart` يعرّف عقد `PurchaseInvoicesRepository`.
  - `data/repositories/purchase_invoices_repository_impl.dart` يطبّق العقد ويحوّل نتائج Data إلى `Either<Failure, ...>`.
  - `data/datasources/purchase_invoices_remote_data_source_impl.dart` يملك تفاصيل API وPostgREST والتحويل.
  - DI في `purchase_invoices_di.dart` يربط التنفيذ بالعقد.
- **النتيجة:** Presentation تتعامل مع Cubit/Domain contract بدلاً من استيراد Remote DataSource. هذا النمط هو المرجع الجيد عند إصلاح Inventory وEmployees.

### ORG-01 — نظرة الهيكل تستخدم Module Overview المشترك وتراعي الوصول
- **التصنيف:** تنفيذ مطابق.
- **الأولوية:** لا إجراء.
- **الدليل:** `organization_overview_screen.dart` يستخدم `AppModuleOverviewTemplate`، ويعرض روابط الفروع والموظفين ونقاط البيع وفق صلاحيات القراءة/الإدارة، مع روابط العملات وأسعار الصرف.
- **النتيجة:** لا حاجة لبطاقات Overview مخصصة أو تكرار شجرة التنقل داخل الميزة.

### ORG-02 — قائمة الفروع تستخدم CRUD Core، وتفاصيل الفرع تستخدم DetailPageTemplate
- **التصنيف:** تنفيذ مطابق.
- **الأولوية:** لا إجراء.
- **الدليل:**
  - `org_screen.dart` يعرض `CrudListScreen` مع `branchesListConfig`.
  - `branches_list_config.dart` يحدد البحث والفرز والإحصاءات وأفعال الإضافة/التعديل/تغيير الحالة.
  - `branch_details_page.dart` يستخدم `DetailPageTemplate` ويحمّل الفرع حسب المعرف ويعرض الهوية والإجراءات وروابط المستودعات.
- **النتيجة:** الفرع كيان مستقل؛ القائمة لا ينبغي أن تتحول إلى شجرة متداخلة لمجرد وجود مستودعات تابعة له.

### ORG-03 — قوائم المستودعات تستخدم CRUD Core مع نطاق واضح
- **التصنيف:** تنفيذ مطابق.
- **الأولوية:** لا إجراء.
- **الدليل:**
  - `branch_warehouses_page.dart` و`central_warehouses_page.dart` يركبان `CrudListScreen`.
  - `warehouses_list_config.dart` يميز مستودعات الفرع عن المستودعات المركزية، ويحدد مسار الرجوع وإجراءات القائمة.
  - `org_list_cubits.dart` يفصل تحميل الفروع والمستودعات، ويمرر نطاق الفرع إلى استعلام المستودعات.
- **النتيجة:** المركزي ليس فرعاً افتراضياً؛ يجب أن يبقى نطاقاً مستقلاً بصلاحية `warehouse.central.access`. وقائمة المستودعات التابعة يجب أن تظل CRUD مستقلة حتى لو كان الوصول إليها من تفاصيل الفرع.

### ORG-04 — محررا الفرع والمستودع يستخدمان EntityEditor
- **التصنيف:** تنفيذ مطابق.
- **الأولوية:** لا إجراء.
- **الدليل:**
  - `branch_editor.dart` يستخدم `EntityEditor` و`EntityEditorConfig` مع dirty state والتحقق والصلاحية ورسائل الفشل.
  - `warehouse_editor.dart` يستخدم دورة `EntityEditor`، ويتحقق من أثر تغيير/تعطيل مستودع DAMAGED قبل الحفظ.
- **النتيجة:** هذه أمثلة مناسبة لقالب محرر الكيان. لا حاجة إلى إنشاء محررات مستقلة ذات دورة حفظ/إغلاق/dirty state موازية.

### ORG-05 — الموظفون منفصلون كميزة/كيان وظيفي، لكن حدود الطبقات غير مكتملة
- **التصنيف:** مخالفة Clean Architecture مؤكدة.
- **الأولوية:** عالية.
- **الدليل:**
  - `employees_page.dart` يستورد `employees_repository.dart` من مجلد Data ويحتفظ بحقل من النوع `EmployeesRepository`.
  - `employee_editor.dart` و`employees_cubit.dart` يستوردان النوع نفسه من Data.
  - `employees_repository.dart` هو تنفيذ ملموس يتعامل مع `IApiClient` وPostgREST، ولا يظهر عقد Repository مستقل في Domain ضمن الملفات المفحوصة.
- **المشكلة:** Presentation تعتمد مباشرة على concrete Data repository؛ هذا يعكس اتجاه الاعتماد ويصعّب اختبار Use Cases/Domain بمعزل عن الشبكة.
- **المعالجة المقترحة:** إنشاء عقد `EmployeesRepository` في `employees/domain`، وجعل تنفيذ Data يطبقه، ثم حقن العقد في Cubit/Editor عبر DI. لا تنقل تفاصيل Dio/PostgREST أو استعلامات الجداول إلى Domain.
- **ملاحظة:** قائمة الموظفين نفسها تستخدم `CrudListScreen` و`CrudListConfig`، لذلك المشكلة معمارية وليست نقصاً في قالب القائمة.

### INV-01 — أرصدة المخزون وسجل المتغير يستخدمان محرك القائمة
- **التصنيف:** تنفيذ مطابق مع قائمة قراءة.
- **الأولوية:** لا إجراء على القالب.
- **الدليل:** `inventory_page.dart` و`inventory_list_config.dart` يركبان `CrudListScreen` مع `CrudCapabilities` التي تعطل الإضافة وإجراءات الصفوف والتكرار والتحديد الجماعي. التمثيل Table/Cards والفلاتر والفرز تبقى في إعداد الميزة.
- **النتيجة:** هذه قراءة أرصدة/حركات وليست CRUD تعديلياً. لا تضف أفعال تعديل مخزون مباشرة إلى القائمة؛ استخدم مستندات التحويل/التسوية ذات دورة الحياة المحكومة.

### INV-02 — مستند التحويل ومحرره استثناء مركب مشروع
- **التصنيف:** اختلاف مبرر.
- **الأولوية:** لا إجراء لإلغاء الاستثناء.
- **الدليل:**
  - `transfer_list_page.dart` و`transfer_list_config.dart` يستخدمان `CrudListScreen` للقائمة.
  - `transfer_document_page.dart` يختار بين محرر المسودة والتفاصيل حسب الحالة والصلاحية.
  - `transfer_editor_page.dart` يستخدم إطار النموذج وملخصاً ثابتاً وإدخال المتغيرات/الكميات.
  - `transfer_detail_page.dart` يعرض حالة التحويل والكميات المطلوبة/المشحونة/المستلمة والتالفة/المفقودة.
  - `crud_exceptions.dart` يسجل مستند التحويل ومحرره كـ `compositeDocument`.
- **النتيجة:** رأس التحويل وخطوطه ومراحله لا تمثل CRUD مسطحاً. الاستثناء مبرر ومحدد بالملفات، والقائمة نفسها لا تتجاوز المحرك.

### INV-03 — مستند التسوية/الجرد منفصل عن قائمته
- **التصنيف:** اختلاف مبرر.
- **الأولوية:** لا إجراء على القالب.
- **الدليل:** `count_list_page.dart` و`count_list_config.dart` يستخدمان محرك CRUD، بينما `count_document_page.dart` و`count_editor_page.dart` مسجلان في `crud_exceptions.dart` كمستند مركب B7.
- **النتيجة:** لا تحول مستند الجرد إلى محرر CRUD عادي؛ يجب أن تبقى لقطة الكميات والاعتماد/الترحيل والعكس محكومة بدورة المستند.

### INV-04 — Data يستورد مفاتيح Presentation
- **التصنيف:** مخالفة Clean Architecture مؤكدة.
- **الأولوية:** عالية.
- **الدليل:**
  - `lib/app/features/inventory/transfers/data/transfer_repository.dart` يستورد `../presentation/transfer_keys.dart`.
  - `lib/app/features/inventory/adjustments/data/count_repository.dart` يستورد `../presentation/count_keys.dart`.
  - في الملف الثاني، أنواع مثل `CountStockChanged` و`CountMissingCost` تبني Failure باستخدام مفاتيح من Presentation.
- **المشكلة:** Data لا يجوز أن يعتمد على Presentation. كما أن ربط أخطاء طبقة البيانات بمفاتيح عرض وترجمة يجعل Data يعرف كيف ستعرض الواجهة الخطأ.
- **المعالجة المقترحة:** إرجاع أخطاء/أكواد نطاقية مستقلة عن مفاتيح الواجهة، ثم تحويلها إلى AppKey في Presentation أو عبر Mapper في نقطة مناسبة لا تعكس اتجاه الاعتماد. لا تنقل Widgets أو Localization إلى Data.
- **المرجع:** `docs/architecture/ARCHITECTURE_RULES.md` ينص صراحة على أن Data لا يستورد Presentation.

