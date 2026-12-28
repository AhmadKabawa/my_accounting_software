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

### P-02 — أهداف ربط قاعدة التسعير تعرض جميع أنواع الربط دفعة واحدة

- **الملف:** `lib/app/features/pricing/price_rules/presentation/pricing_rule_v2_editor_sections.dart`، قسم `PricingRuleV2TargetsSection`.
- **الدليل:** حلقة العرض تمر على `product` و`category` و`tag` و`brand` و`product_type` وتبني منتقي Core لكل نوع دائماً. تحميل الخيارات يتم عبر `repository.getLookup(...)`.
- **المشكلة المرصودة:** تجربة الربط مزدحمة، ومالك المشروع أفاد بأن حقول جلب تصنيف/بيانات المنتج داخل القاعدة لا تعمل كما ينبغي. لم يُجر اختبار حي للـ RPC أو Lookups، لذلك سبب عدم عمل الجلب غير محسوم.
- **الاقتراح:** استبدال العرض الدائم بخطوتين:
  1. حقل اختيار متعدد لأنواع الارتباط المراد تطبيق القاعدة عليها (منتج، تصنيف، وسم، ماركة، نوع منتج).
  2. بعد اختيار الأنواع فقط، تظهر منتقيات Core الخاصة بكل نوع مختار، مع بحث وتحميل وحالات خطأ/إعادة محاولة، ثم شرائح توضح القيم المختارة وإمكانية إزالتها.
- **قواعد مهمة:** عدم فقد الاختيارات عند إضافة نوع آخر أو إزالته؛ لا تُحذف أهداف النوع المخفي تلقائياً دون تأكيد؛ احترام الأهداف المثبتة/المقفلة مثل `lockedProductId`؛ إبقاء التحقق والحفظ على Repository/Backend.
- **الحكم:** تحسين UI/UX مطلوب، مع عطل Lookup مبلغ عنه يحتاج إعادة إنتاج واختباراً مستقلاً.
- **الأولوية:** عالية وظيفياً وتجريبياً.

### P-03 — Price Alerts تتجاوز Repository

- **الملف:** `lib/app/features/pricing/price_alerts/presentation/price_alerts_screen.dart`
- **الدليل:** Presentation تنشئ `IApiClient` وتستدعي RPC `get_price_alerts_by_product` مباشرة، وتتعامل مع ApiException/ExceptionMapper.
- **المعيار الصحيح:** Data Source ثم `PricingRepository` ثم Cubit/Presentation.
- **الحكم:** مخالفة Clean Architecture فعلية.
- **الأولوية:** عالية.

### P-04 — اعتماد Data على Presentation في Pricing

- **الملف:** `lib/app/features/pricing/shared/data/pricing_repository_impl.dart`
- **الدليل:** استيراد `pricing/shared/presentation/localization/pricing_keys.dart` واستخدام مفاتيح واجهة العرض عند تحويل الأخطاء.
- **المعيار الصحيح:** مفاتيح/أنواع أخطاء محايدة في Domain أو عقد أخطاء لا يعتمد على Presentation.
- **الحكم:** مخالفة اتجاه اعتماد.
- **الأولوية:** عالية.

### P-05 — Domain يعتمد على نوع Pagination موجود في Presentation

- **الملف:** `lib/app/features/pricing/shared/domain/pricing_repository.dart`
- **الدليل:** استيراد `core/presentation/state_management/paged_list/paged_result.dart`.
- **المقارنة:** Parties يستخدم `core/foundation/types/paginated_result.dart`.
- **المعيار الصحيح:** عقد Pagination محايد في Foundation/Domain، لا في Presentation.
- **الحكم:** مخالفة حدود الطبقات.
- **الأولوية:** متوسطة-عالية.

### P-06 — اختيار العملة في محرري سعر المنتج وتكلفة السوق

- **الملفات:**
  - `lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_price_form.dart`
  - `lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_market_cost_form.dart`
- **الدليل:** اختيار العملة باستخدام `SearchableDropdown<int>` بدلاً من منتقي الكيان المشترك.
- **المعيار الصحيح:** `CoreEntityPickerField`.
- **الحكم:** مخالفة مسجلة في `test/architecture/crud_exceptions.dart` ضمن deprecated exceptions.
- **الأولوية:** متوسطة.

### P-07 — خيارات ترتيب قواعد الأسعار غير معرفة

- **الملف:** `lib/app/features/pricing/price_rules/presentation/price_rules_list_config.dart`
- **الدليل:** `CrudSortConfig` يحدد `options: const []` و`apply/applyTable` فارغتين.
- **الحكم:** نقص في عقد Backend/الاستعلام، وليس نقصاً في Core. لا تستخدم فرزاً محلياً لصفحة واحدة إذا كان المطلوب ترتيب النتائج كلها.
- **الأولوية:** متوسطة.

### P-08 — محرر تحميل قائمة الأسعار وقواعدها

- **الملفات:** `price_list_editor_loader.dart` و`price_rule_editor_loader.dart`.
- **الدليل:** أغلفة تحميل/خطأ مستقلة حول المحررات.
- **المعيار الصحيح:** الاستفادة من حالات التحميل والخطأ وإعادة المحاولة في دورة حياة Core.
- **الحكم:** دين توحيد مسجل؛ أثره أقل من P-01.
- **الأولوية:** متوسطة/منخفضة.

### P-09 — إدخال رمز العميل/المورد يدوياً

- **الملفات:**
  - `lib/app/features/parties/presentation/widgets/party_editor_fields.dart`
  - `lib/app/features/parties/presentation/widgets/party_editor_sections.dart`
  - `lib/app/features/parties/data/party_mapping.dart`
- **الدليل:** `code` هو TextEditingController ويظهر كـ AppTextField قابل للتحرير، ثم يرسل إلى `supplier_code` أو `customer_code`.
- **المطلوب:** الرمز يُولّد تلقائياً ولا يُطلب من المستخدم إدخاله.
- **الاقتراح المفضل:** التوليد في Backend لضمان عدم التكرار والتزامن، وإرجاع الرمز ضمن نتيجة الحفظ؛ الواجهة تعرضه بعد الإنشاء كقيمة للقراءة فقط. لا تعتمد على توليد Frontend وحده إلا إذا كان هناك عقد صريح يضمن التفرد.
- **قرار مطلوب:** هل يوجد حالياً Trigger/RPC يولد الرمز أم أن الحقل مطلوب من العميل؟ لم يُفحص تنفيذ قاعدة البيانات الحي ضمن هذا التدقيق.
- **الحكم:** مخالفة UX للطلب الحالي، مع حاجة لحسم عقد Backend.
- **الأولوية:** عالية.

### P-10 — البريد الإلكتروني يظهر للعميل والمورد معاً

- **الملفات:** `party_editor_fields.dart` و`party_editor_sections.dart` و`party_detail_page.dart` و`party_models.dart`.
- **الدليل:** `PartyDraft.email` حقل مشترك، ويظهر في `PartyIdentityFields` و`AppDetailFields` دون شرط يميّز العميل عن المورد.
- **طلب المالك:** البريد ليس مطلوباً للزبون حالياً، ويجب إيقاف/إخفاء الحقل للعميل مؤقتاً.
- **الاقتراح:** إخفاء إدخال البريد وعرضه في تفاصيل العميل مؤقتاً، مع عدم حذف بيانات البريد القديمة من قاعدة البيانات أو إسقاط الحقل المشترك قبل قرار Domain/Backend. إبقاء البريد للمورد إن كان مطلوباً تجارياً.
- **الحكم:** مخالفة لمتطلب UX الحالي.
- **الأولوية:** متوسطة.

### P-11 — تكرار العنوان في بيانات العميل

- **الملفات:** `party_editor_sections.dart` و`party_detail_page.dart` و`party_children_section.dart` و`address_editor.dart`.
- **الدليل:** يوجد حقل `PartyDraft.address` ضمن البيانات الأساسية، وفي الوقت نفسه يوجد قسم عناوين مستقل للعميل يستخدم `CustomerAddress` و`CustomerAddressDraft` مع تسمية ومدينة وهاتف وعنوان افتراضي.
- **المشكلة:** مصدران مختلفان للعنوان قد يربكان المستخدم: عنوان نصي عام في الهوية، ومنظومة عناوين متعددة في قسم التفاصيل.
- **الاقتراح:** اعتماد منظومة عناوين العميل متعددة السجلات كمصدر العناوين الأساسي، وإخفاء حقل العنوان العام من نموذج العميل بعد التأكد من عدم وجود استخدام خلفي يعتمد عليه. تحديد عنوان افتراضي واضح للعرض والفواتير. لا تحذف العمود أو البيانات قبل ترحيل/توافق Backend.
- **الحكم:** ازدواجية UX/Domain تحتاج قراراً، وليست مجرد تكرار بصري.
- **الأولوية:** متوسطة-عالية.

### P-12 — بطاقات الإحصاءات أعلى قائمة الأطراف تعيد التحميل عند الضغط

- **الملفات:** `party_stats_bar.dart` و`party_list_cubit.dart` و`party_stats_cubit.dart`.
- **الدليل:** اختيار البطاقة ينفذ `setQuery`، وكل `fetch` في PartyListCubit يستدعي `unawaited(stats.load(query))`.
- **المقارنة:** `brands_list_config.dart` يستخدم `BrandStatsCubit` منفصلاً؛ اختيار فلتر الحالة يغير قائمة Brands، بينما إحصاءاتها لا يعاد تحميلها مع كل تغيير فلتر، ويتم تحديثها عند Mutation عبر `onMutated`.
- **المشكلة:** إعادة جلب عدادات الأطراف عند التنقل بين فلاتر الإحصاءات تزيد الطلبات وتجعل البطاقات تبدو وكأنها تعيد تحميل نفسها، بخلاف سلوك Brands.
- **الاقتراح:** فصل تحميل counts عن fetch القائمة: تحميلها أول مرة، وتحديثها عند mutation أو عند تغير نطاق البيانات/الصلاحية فعلياً، لا لمجرد الضغط على بطاقة تغيّر فلتر العرض. إبقاء حالة loading مستقلة عند الحاجة.
- **الحكم:** اختلاف سلوك غير مبرر مقارنة بالـ Standard المقارن.
- **الأولوية:** متوسطة.

### P-13 — أنواع الأطراف والأدوار، وهل الموظف Party؟

- **الملفات:** `lib/app/features/parties/domain/party_models.dart` و`lib/app/features/org/employees/domain/employee.dart` و`lib/app/features/org/employees/presentation/employee_editor.dart`.
- **الدليل:** `PartyKind` يحتوي حالياً `supplier` و`customer` فقط. الموظف له Feature مستقلة تحت `lib/app/features/org/employees` ونموذج `Employee` وRepository ومحرر مستقل، ويمكن ربطه بهوية Party عبر `partyId/linkPartyId`.
- **الحكم:** الموظف ليس دوراً ثالثاً في شاشة العملاء/الموردين، ولا ينبغي إضافته كخيار PartyKind. له قسم مستقل في الهيكل الحالي، وهذا فصل مبرر يجب الحفاظ عليه.
- **المطلوب:** التأكد من أن واجهة إضافة العميل/المورد لا تعرض أنواع أدوار غير مدعومة. أي دور تجاري جديد (مثل جهة أخرى) لا يضاف قبل تحديد قواعده وملكيته وصلاحياته.
- **الأولوية:** متوسطة للمراجعة، ولا يوجد طلب لنقل الموظفين إلى Parties.

### P-14 — تفاصيل المورد/العميل ومستويات التنقل

- **الملفات:** `party_detail_page.dart` و`party_children_section.dart` و`parties_routes.dart`.
- **الدليل الحالي:** صفحة التفاصيل تستخدم `DetailPageTemplate` وتعرض بيانات الهوية والدور والرصيد، ثم تعرض ملاحظات المورد أو عناوين العميل داخل قسم مدمج. توجد أيضاً إجراءات تنقل منفصلة مثل كشف الحساب المالي.
- **ملاحظة المالك:** تجربة الاستخدام تبدو وكأنها تنتقل إلى صفحة ثانية داخل التفاصيل، أي مستويان من التفاصيل، ويريد دراسة طريقة عرض أفضل.
- **نتيجة التحقق:** المصدر المفحوص لا يثبت وجود صفحة تفاصيل ثانية متداخلة لعناوين/ملاحظات الطرف؛ هذه الأقسام مدمجة حالياً. يوجد مسار منفصل لكشف الحساب. قد يكون المقصود شاشة/مسار آخر أو سلوكاً فعلياً يحتاج إعادة إنتاج.
- **الاقتراح:** مراجعة رحلة المستخدم كاملة على الويب وتوثيق المسارات الفعلية. الأفضل غالباً إبقاء صفحة تفاصيل واحدة، مع تبويبات أو أقسام واضحة داخلها، وعدم إنشاء Detail Page ثانية إلا إذا كان المحتوى كياناً مستقلاً ذا دورة حياة/صلاحيات مستقلة. كشف الحساب يبقى صفحة مالية مستقلة لأنه سياق وظيفي مختلف.
- **الحكم:** بلاغ UX يحتاج إعادة إنتاج؛ لا نعدّه مخالفة مثبتة قبل تحديد الصفحة الثانية المقصودة.
- **الأولوية:** متوسطة.

## 5. ملاحظات مبررة لا ينبغي توحيدها قسراً

1. فصل حقول العميل عن المورد داخل `PartyRoleFields` مبرر: حد الائتمان وقائمة الأسعار للعميل، وشروط الدفع وبيانات الشركة للمورد.
2. اختلاف حقول محرر قاعدة التسعير عن محرر قائمة الأسعار مبرر؛ لكن دورة حياة المحرر المشتركة يجب أن تبقى في Core.
3. Product Pricing داخل تفاصيل المنتج مساحة عمل مركبة مرتبطة بالمنتج والمتغيرات والصلاحيات؛ لا تحوّل إلى CRUD List مستقلة.
4. اختلاف أعمدة وبطاقات العميل والمورد بحسب الدور مبرر.
5. الموظف له Feature مستقلة في Org، وليس نوع Party إضافياً.

## 6. اقتراح تجربة ربط أهداف قاعدة التسعير

التدفق المقترح:

1. عنوان واضح: «تطبيق القاعدة على».
2. منتقي متعدد لأنواع الهدف: منتجات، تصنيفات، وسوم، ماركات، أنواع منتجات.
3. لا تظهر منتقيات التفاصيل قبل اختيار النوع.
4. عند اختيار نوع، يظهر منتقي Core خاص به مع بحث خادمي وPagination/تحميل إضافي ورسائل خطأ وإعادة محاولة.
5. يمكن اختيار عدة قيم داخل كل نوع، وتظهر كشرائح قابلة للإزالة.
6. إذا أزيل نوع، يعرض تأكيداً إذا كانت له قيم مختارة؛ لا تُفقد البيانات بصمت.
7. عرض ملخص نهائي يوضح من ستشملهم القاعدة قبل الحفظ.
8. تغطية الاختبارات: اختيار أكثر من نوع، إزالة نوع، الاحتفاظ بالاختيارات، فشل Lookup، إعادة المحاولة، نتائج بحث متأخرة، هدف مقفل من سياق المنتج، وقراءة القاعدة القديمة.

هذا اقتراح UI/UX؛ يجب أولاً إعادة إنتاج مشكلة جلب التصنيفات والتأكد من صحة RPC وعقد Lookup قبل نسبتها إلى الواجهة.

## 7. أولويات الإصلاح المجمعة

| الأولوية | البنود |
|---|---|
| P0/P1 — عالية | P-01 دورة حياة محرر القاعدة؛ P-02 أهداف الربط وتجربة Lookup؛ P-03 API مباشر من Price Alerts؛ P-04 اعتماد Data على Presentation؛ P-09 توليد الرمز |
| P1 — متوسطة-عالية | P-05 Pagination contract؛ P-11 ازدواجية العناوين |
| P2 — متوسطة | P-06 منتقي العملة؛ P-07 ترتيب القواعد؛ P-10 البريد للعميل؛ P-12 إحصاءات الأطراف؛ P-13 مراجعة الأدوار؛ P-14 رحلة التفاصيل |
| P3 — منخفضة/متوسطة | P-08 أغلفة تحميل المحررات |

## 8. خطة التحقق قبل التنفيذ

- [ ] إعادة إنتاج جلب المنتجات والتصنيفات والوسوم والماركات وأنواع المنتجات داخل محرر القاعدة، وتسجيل طلب/استجابة كل Lookup.
- [ ] تحديد ما إذا كان تعطل Lookup من RPC أو mapping أو صلاحيات أو query أو حالة الواجهة.
- [ ] تحديد الجهة المسؤولة عن توليد customer_code وsupplier_code والتحقق من التفرد والتزامن.
- [ ] اعتماد قرار وظيفي موثق بشأن بريد العميل.
- [ ] اعتماد مصدر العناوين النهائي للعميل وخطة ترحيل آمنة إن لزم.
- [ ] إعادة إنتاج مسار «صفحة تفاصيل ثانية» وتسجيل اسم Route/URL أو لقطة شاشة.
- [ ] اختبار أن بطاقات إحصاءات الأطراف لا تعيد جلب العدادات لمجرد تبديل الفلتر، وأنها تتحدث بعد الإضافة والتعديل والحذف.
- [ ] إضافة اختبارات حدود الطبقات: منع Domain/Data من استيراد Presentation.
- [ ] تشغيل اختبارات الميزات والمعمارية ثم الاعتماد على CI الأخضر والـ SHA عند إعلان نجاح التحقق.

## 9. حدود هذا التقرير

- هذا توثيق Static Source Review على Commit المذكور، وليس تأكيداً بأن كل وظيفة تعمل على Backend الفعلي.
- الملاحظات التي ذكرها مالك المشروع أُدرجت حتى لو لم يمكن إثبات سببها من المصدر؛ وقد وُسمت بوضوح بأنها تحتاج إعادة إنتاج.
- لا توجد تعديلات على التطبيق أو قاعدة البيانات في هذا الفرع؛ التغيير المقصود هو إضافة هذا التقرير فقط.
