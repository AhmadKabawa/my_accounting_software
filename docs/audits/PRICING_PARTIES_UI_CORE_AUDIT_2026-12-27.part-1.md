# تدقيق UI/Core وClean Architecture — التسعير والأطراف

- **تاريخ الفحص والتوثيق:** 2026-12-27
- **المستودع:** `AhmadKabawa/my_accounting_software`
- **الفرع المرجعي وقت الفحص:** `main`
- **Commit المرجعي:** `56f4de0e3380e323e059684b2817c32b7b24a958`
- **فرع هذا التقرير:** `docs/audit-pricing-parties-2026-12-27`
- **نوع العمل:** تدقيق وتوثيق فقط. لم تُعدّل ملفات التطبيق أو قواعد البيانات أو العقود الخلفية، ولم تُنشأ قوالب Core.

> هذا التقرير يجمع نتائج فحص المصدر مع الملاحظات التشغيلية التي أضافها مالك المشروع. كل ملاحظة موسومة بوضوح: «مؤكدة من المصدر»، أو «بلاغ مالك يحتاج إعادة إنتاج»، أو «اقتراح تصميم». لا تعتبر الملاحظات التشغيلية إثباتاً بأن Backend هو سبب المشكلة قبل إعادة إنتاجها.

## 1. نطاق الفحص

### داخل النطاق — فحص تفصيلي

1. **Pricing**
   - شاشة النظرة العامة.
   - قوائم الأسعار CRUD والقائمة والمحرر.
   - قواعد الأسعار CRUD والمحرر، وخطوط الأسعار وأهداف الربط Lookups.
   - تنبيهات الأسعار.
   - محررات أسعار المنتج وتكلفة السوق داخل تفاصيل المنتج.
2. **Parties**
   - شاشة النظرة العامة.
   - قوائم العملاء والموردين والفلاتر والبطاقات والإحصاءات.
   - إنشاء وتعديل العميل والمورد.
   - حقول الهوية والدور والرمز والبريد والعنوان.
   - صفحة التفاصيل، الأرصدة، عناوين العملاء وملاحظات الموردين.
3. **Core**
   - قوالب Overview وCRUD وDetails وEntity Editor.
   - منتقي الكيانات، جداول البيانات، الإحصاءات، Pagination.
4. **Architecture & Tests**
   - اتجاه الاعتمادات بين Presentation وDomain وData.
   - الاختبارات المعمارية واختبارات الميزات والاستثناءات المسجلة.

### خارج النطاق

- لم تتم إعادة مراجعة بقية التطبيق تفصيلياً؛ استُخدمت شاشة العلامات التجارية (Brands) كمرجع مقارن لسلوك إحصاءات القائمة فقط.
- لا يشمل هذا العمل تشغيل Flutter أو الاختبارات أو CI، ولا فحصاً حياً لاستجابات Supabase أو RPC أو سياسات RLS.
- لا يشمل تعديل أي كود أو Backend أو migrations أو إعدادات نشر.

## 2. صفحات وملفات تمت مراجعتها

### Pricing

| الصفحة / الوظيفة | الملفات الأساسية |
|---|---|
| Overview | `lib/app/features/pricing/presentation/pricing_overview_screen.dart` |
| Price Lists | `lib/app/features/pricing/price_lists/presentation/price_lists_screen.dart` |
| Price Lists config/data | `lib/app/features/pricing/price_lists/presentation/price_lists_list_config.dart`، `price_lists_data_section.dart` |
| Price List editor | `lib/app/features/pricing/price_lists/presentation/price_list_editor_dialog.dart`، `price_list_editor_loader.dart` |
| Price Rules | `lib/app/features/pricing/price_rules/presentation/price_rules_screen.dart` |
| Price Rules config/data | `lib/app/features/pricing/price_rules/presentation/price_rules_list_config.dart`، `price_rules_data_section.dart` |
| Rule editor | `lib/app/features/pricing/price_rules/presentation/pricing_rule_v2_editor_dialog.dart`، `pricing_rule_v2_editor_sections.dart`، `pricing_rule_v2_editor_dialog_fields.part.dart`، `pricing_rule_v2_editor_dialog_form.part.dart` |
| Rule editor loading | `lib/app/features/pricing/price_rules/presentation/price_rule_editor_loader.dart` |
| Price Alerts | `lib/app/features/pricing/price_alerts/presentation/price_alerts_screen.dart` |
| Product pricing | `lib/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_block.dart`، `product_pricing_content.dart`، `product_pricing_matrix_section.dart` |
| Product price forms | `lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_price_form.dart`، `product_market_cost_form.dart` |
| Pricing repository/data | `lib/app/features/pricing/shared/domain/pricing_repository.dart`، `lib/app/features/pricing/shared/data/pricing_repository_impl.dart`، `pricing_remote_data_source.dart` |

### Parties

| الصفحة / الوظيفة | الملفات الأساسية |
|---|---|
| Overview | `lib/app/features/parties/presentation/parties_overview_screen.dart` |
| Customer/Supplier list | `lib/app/features/parties/presentation/pages/party_list_page.dart` |
| List config/data | `lib/app/features/parties/presentation/party_list_config.dart`، `party_list_data_section.dart` |
| List state/stats | `party_list_cubit.dart`، `party_stats_cubit.dart`، `widgets/party_stats_bar.dart` |
| Detail page | `lib/app/features/parties/presentation/pages/party_detail_page.dart` |
| Detail child sections | `lib/app/features/parties/presentation/widgets/party_children_section.dart` |
| Role editor | `lib/app/features/parties/presentation/widgets/party_role_editor.dart` |
| Identity/role fields | `lib/app/features/parties/presentation/widgets/party_editor_fields.dart`، `party_editor_sections.dart` |
| Address editor | `lib/app/features/parties/presentation/dialogs/address_editor.dart` |
| Lookup field | `lib/app/features/parties/presentation/widgets/party_lookup_field.dart` |
| Domain model | `lib/app/features/parties/domain/party_models.dart`، `party_children.dart` |
| Mapping/repository | `lib/app/features/parties/data/party_mapping.dart`، `parties_remote.dart`، `parties_repository_impl.dart` |
| Routes | `lib/app/features/parties/presentation/routing/parties_routes.dart` |

### Core والمعايير والاختبارات

- `lib/app/core/presentation/widgets/app_page_template/app_page_templates.dart`
- `lib/app/core/presentation/widgets/crud_list/crud_list_screen.dart`
- `lib/app/core/presentation/widgets/crud_list/crud_list_config.dart`
- `lib/app/core/presentation/widgets/crud_list/crud_data_section.dart`
- `lib/app/core/presentation/widgets/crud_editor/crud_editor.dart`
- `lib/app/core/presentation/widgets/entity_editor/entity_editor.dart`
- `lib/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart`
- `test/architecture/crud_screens_use_engine_test.dart`
- `test/architecture/crud_exceptions.dart`
- `test/architecture/screen_standard_test.dart`
- `test/architecture/ui_quality_gate_test.dart`
- `test/architecture/feature_imports_test.dart`
- `test/architecture/no_raw_ui_in_features_test.dart`
- `test/features/parties/party_cubit_test.dart`
- `test/features/parties/party_models_test.dart`
- `test/features/parties/party_save_test.dart`
- `test/features/pricing/price_list_editor_responsive_test.dart`
- `test/features/pricing/price_rule_editor_responsive_test.dart`
- `test/features/pricing/pricing_filter_pickers_test.dart`
- `test/features/pricing/pricing_editor_loader_test.dart`

### ملف المقارنة خارج النطاق التفصيلي

- `lib/app/features/catalog/brands/presentation/brands_list_config.dart`
- `lib/app/features/catalog/brands/presentation/pages/brands_screen.dart`

استُخدم فقط لمقارنة نمط تحديث إحصاءات القائمة، وليس كتدقيق شامل لقسم Catalog.

## 3. خريطة القوالب ومطابقتها

| الشاشة | القالب/المكون الحالي | الحكم |
|---|---|---|
| Pricing Overview | `AppModuleOverviewTemplate` | مطابق |
| Parties Overview | `AppModuleOverviewTemplate` | مطابق |
| Price Lists | `CrudListScreen` + `CrudListConfig` + `CrudDataSection` | مطابق |
| Price Rules | `CrudListScreen` + `CrudListConfig` + `CrudDataSection` | مطابق للقائمة؛ المحرر يحتاج توحيد دورة الحياة |
| Party customer/supplier list | قائمة واحدة تعتمد `PartyKind` وCRUD Core | جيد؛ اختلاف الحقول حسب الدور مبرر |
| Party Details | `DetailPageTemplate` + `AppDetailHeader` + `AppDetailFields` | مطابق |
| Party Role Editor | `EntityEditor` مع حقول Feature | جيد |
| Address Editor | `EntityEditor` مع حقول العنوان | جيد |
| Price Rule Editor | `AppFormDialog` ودورة حياة مستقلة | دين/مخالفة مسجلة؛ راجع القسم 4 |
| Price Alerts | قائمة وتحميل وPagination مخصصة | استثناء مؤقت؛ لا تنشأ قالباً جديداً |
| Product Pricing | أقسام مركبة ضمن Product Details | استثناء مبرر؛ ليس CRUD مستقلاً |

## 4. المشاكل والملاحظات المؤكدة من المصدر

### P-01 — محرر قاعدة التسعير لا يستخدم دورة حياة Core الموحدة

- **الملف:** `lib/app/features/pricing/price_rules/presentation/pricing_rule_v2_editor_dialog.dart`
- **الدليل:** يدير المحرر داخلياً `_saving` و`_dirty` و`_serverError` و`_validationKey` وControllers وحالة الاستعادة، ويستخدم `AppFormDialog`.
- **المعيار الصحيح:** `EntityEditor` / `EntityEditorConfig` أو `CrudEditorDialog` بحسب عقد CRUD، مع إبقاء حقول قاعدة التسعير داخل Feature.
- **الحكم:** مخالفة/دين مسجل في `test/architecture/crud_exceptions.dart`.
- **الأولوية:** عالية.

