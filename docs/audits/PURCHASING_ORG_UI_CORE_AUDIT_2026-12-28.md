# تدقيق UI/Core وClean Architecture — المشتريات والهيكل التنظيمي

- **تاريخ الفحص والتوثيق:** 2026-12-28
- **المستودع:** `AhmadKabawa/my_accounting_software`
- **الفرع الذي أضيف إليه التقرير:** `docs/audit-pricing-parties-2026-12-27`
- **فرع المصدر المرجعي:** `main`
- **Commit المصدر الذي تمت مراجعته:** `56f4de0e3380e323e059684b2817c32b7b24a958`
- **Commit الفرع قبل إضافة هذا التقرير:** `f5e7b369758289a22fa6f8be5315146f117c2f53`
- **نوع العمل:** فحص ساكن للكود والوثائق والاختبارات، وتوثيق النتائج فقط.

> لا يتضمن هذا العمل تعديلات على Dart/Flutter أو Core أو Backend أو Supabase أو migrations. لم تُشغّل اختبارات Flutter أو Analyze أو CI، ولم يتم اختبار API/RPC/RLS حياً. لذلك لا تعني مراجعة الكود أن التدفقات تعمل وقت التشغيل أو أن عقد الخادم سليم.

## 1. نطاق الفحص

### داخل النطاق — فحص تفصيلي

1. **المشتريات Purchasing**
   - صفحة النظرة العامة ومسارات الوحدة.
   - قائمة فواتير الشراء: محرك CRUD، الإحصاءات، البحث، الفلاتر، الفرز، الترقيم، الجدول والبطاقات، الصلاحيات.
   - إنشاء وتعديل مسودة فاتورة الشراء.
   - رأس الفاتورة: المورد، الفرع، العملة، سعر الصرف، التواريخ، المستودع، الملاحظات.
   - إدخال البنود والمنتجات والمتغيرات والكميات والتكاليف والخصومات والضرائب والملخص.
   - تفاصيل الفاتورة، إجراءات المسودة والترحيل، حالات التحميل والخطأ والمنع.
   - حدود Domain/Data/Presentation وRepository/DataSource وDI.

2. **الهيكل التنظيمي Organization**
   - صفحة النظرة العامة وروابط الفروع والموظفين ونقاط البيع والعملات.
   - قائمة الفروع وإحصاءاتها وإجراءاتها.
   - تفاصيل الفرع.
   - قائمة مستودعات الفرع وقائمة المستودعات المركزية.
   - محررات الفرع والمستودع.
   - صفحة الموظفين ومحرر الموظف وعلاقته بالطرف والفرع.
   - الصلاحيات ونطاق الفرع/المستودع وحدود الطبقات.

3. **المخزون المرتبط بالمشتريات والهيكل — فحص حدودي**
   - أرصدة المخزون وسجل حركة المتغير.
   - قائمة تحويلات المخزون ومستند التحويل ومحرره وتفاصيله.
   - قائمة التسويات/الجرد ومستندها وتفاصيلها.
   - سبب إدراج هذه الملفات: شراء الفاتورة يختار مستودعاً ويؤثر في المخزون، والتحويلات والجرد يستهلكان نطاقات المستودعات والفروع. هذا فحص للترابط والمعمارية والقوالب، وليس تدقيقاً شاملاً لكل ميزة Inventory مثل damaged وreorder levels.

### خارج النطاق
- بقية التطبيق خارج المقارنة اللازمة لتحديد Core الصحيح.
- تدقيق قواعد المحاسبة والمخزون أو إعادة حساب تكلفة المتوسط، باستثناء الإشارة إلى حدود الواجهة والعقد الموثق.
- إثبات صحة البيانات الحية أو صلاحيات RLS أو استجابات REST/RPC.
- فحص الطباعة أو POS أو الرواتب أو إعدادات النظام تفصيلياً.
- أي تنفيذ أو تعديل أو تشغيل اختبارات.

## 2. الصفحات والمسارات التي تمت مراجعتها

| الوحدة | الصفحة / المسار | التصنيف |
|---|---|---|
| Purchasing | `/purchasing` | Module overview |
| Purchasing | `/purchasing/invoices` | قائمة فواتير شراء للقراءة/التنقل مع محرك CRUD القياسي وقدرات الكتابة المقيّدة |
| Purchasing | `/purchasing/invoices/new` | محرر مستند مركب / مسودة |
| Purchasing | `/purchasing/invoices/:id` | تفاصيل مستند مركب وإجراءات دورة حياته |
| Organization | `/organization` | Module overview |
| Organization | `/org/branches` | CRUD list للفروع |
| Organization | `/org/branches/:id` | Entity detail للفرع |
| Organization | `/org/branches/:id/warehouses` | CRUD list لمستودعات فرع محدد |
| Organization | `/org/warehouses/central` | CRUD list للمستودعات المركزية غير المسندة |
| Organization | `/org/employees` | CRUD list للموظفين |
| Organization | مسارات `/org/pos-terminals` | راجعت ظهورها في نظرة الوحدة والحدود فقط، لا تدقيق شاشة نقاط البيع بالتفصيل |
| Inventory (حدودي) | `/inventory/balances` و`/inventory/variants/:variantId` | Read-only lists |
| Inventory (حدودي) | `/inventory/transfers` و`/inventory/transfers/:id` | قائمة + مستند مركب |
| Inventory (حدودي) | `/inventory/adjustments` و`/inventory/adjustments/:id` | قائمة + مستند مركب |

## 3. الملفات الأساسية المفحوصة

### Purchasing
- `lib/app/features/purchasing/invoices/presentation/purchasing_overview_screen.dart`
- `lib/app/features/purchasing/invoices/presentation/pages/purchase_invoices_screen.dart`
- `lib/app/features/purchasing/invoices/presentation/purchase_invoices_list_config.dart`
- `lib/app/features/purchasing/invoices/presentation/pages/purchase_invoice_form_screen.dart`
- `lib/app/features/purchasing/invoices/presentation/pages/purchase_invoice_details_screen.dart`
- `lib/app/features/purchasing/invoices/presentation/widgets/form/purchase_form_header.dart`
- `lib/app/features/purchasing/invoices/presentation/widgets/form/purchase_form_lines.dart`
- `lib/app/features/purchasing/invoices/data/repositories/purchase_invoices_repository_impl.dart`
- `lib/app/features/purchasing/invoices/domain/purchase_invoices_repository.dart`
- `lib/app/features/purchasing/invoices/data/datasources/purchase_invoices_remote_data_source_impl.dart`
- `lib/app/features/purchasing/invoices/di/purchase_invoices_di.dart`

### Organization
- `lib/app/features/org/presentation/organization_overview_screen.dart`
- `lib/app/features/org/presentation/org_screen.dart`
- `lib/app/features/org/presentation/branches_list_config.dart`
- `lib/app/features/org/presentation/org_list_cubits.dart`
- `lib/app/features/org/presentation/pages/branch_details_page.dart`
- `lib/app/features/org/presentation/pages/branch_warehouses_page.dart`
- `lib/app/features/org/presentation/pages/central_warehouses_page.dart`
- `lib/app/features/org/presentation/warehouses_list_config.dart`
- `lib/app/features/org/presentation/dialogs/branch_editor.dart`
- `lib/app/features/org/presentation/dialogs/warehouse_editor.dart`
- `lib/app/features/org/domain/org_repository.dart`
- `lib/app/features/org/data/org_repository_impl.dart`
- `lib/app/features/org/employees/presentation/employees_page.dart`
- `lib/app/features/org/employees/presentation/employees_list_config.dart`
- `lib/app/features/org/employees/presentation/employees_cubit.dart`
- `lib/app/features/org/employees/presentation/employee_editor.dart`
- `lib/app/features/org/employees/domain/employee.dart`
- `lib/app/features/org/employees/data/employees_repository.dart`

### Inventory — حدود الارتباط
- `lib/app/features/inventory/presentation/inventory_page.dart`
- `lib/app/features/inventory/presentation/inventory_list_config.dart`
- `lib/app/features/inventory/data/inventory_repository.dart`
- `lib/app/features/inventory/domain/inventory_models.dart`
- `lib/app/features/inventory/transfers/presentation/transfer_list_page.dart`
- `lib/app/features/inventory/transfers/presentation/transfer_list_config.dart`
- `lib/app/features/inventory/transfers/presentation/transfer_document_page.dart`
- `lib/app/features/inventory/transfers/presentation/transfer_editor_page.dart`
- `lib/app/features/inventory/transfers/presentation/transfer_detail_page.dart`
- `lib/app/features/inventory/transfers/data/transfer_repository.dart`
- `lib/app/features/inventory/adjustments/presentation/count_list_page.dart`
- `lib/app/features/inventory/adjustments/presentation/count_list_config.dart`
- `lib/app/features/inventory/adjustments/presentation/count_detail_page.dart`
- `lib/app/features/inventory/adjustments/data/count_repository.dart`

### وثائق وحراس تمت مراجعتها
- `AGENTS.md`
- `docs/ui/screen_type_decision.md`
- `docs/ui/screen_registry.md`
- `docs/ui/screen_exceptions.md`
- `docs/ui/recipes/hierarchy.md`
- `docs/ui/enforcement.md`
- `docs/architecture/ARCHITECTURE_RULES.md`
- `docs/architecture/CORE_MAP.md`
- `docs/design/specs/V2_PURCHASE_INVOICES.md`
- `docs/design/specs/V2_ORG_REDESIGN.md`
- `docs/briefs/inventory-transfers-list-b6.md`
- `test/architecture/feature_imports_test.dart`
- `test/architecture/crud_exceptions.dart`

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
