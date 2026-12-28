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

