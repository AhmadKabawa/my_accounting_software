# تقرير دمج V2 Intake + Print + Picker

تاريخ التنفيذ: 2026-12-19  
المستودع: `AhmadKabawa/my_accounting_software`  
فرع التكامل: `integration/v2-intake-print-picker-combined`  
الأساس المطلوب: `vscode` عند `fc8f2d9ba450d849842f5a1b58160ef0b8be990f`.

## 1. ترتيب الدمج والـ merge commits

تم الالتزام بالترتيب المحدد، وكل مرحلة أُنشئ لها merge commit ذو parentين (رأس التكامل السابق ثم رأس الفرع المصدر)، دون squash أو rebase أو force-push:

| الترتيب | المصدر | رأس المصدر | Merge commit |
|---|---|---|---|
| 1 | `integration/picker-finance-costs-combined` (PR #253) | `56199ec9ba0af63be4a6fa64a716d52ad217a617` | `0164fa44ccf7ddda50136b67ec6da2bc0e0e3a77` |
| 2 | `feat/v2-intake-b` (PR #250) | `f73ca360783e02a0bac97317d5694d8f3db73562` | `f7c541793d0d744ca9dfb081433ed379f589fe0d` |
| 3 | `feat/print-p4` (PR #254) | `533f7bd0ceabb7fac2e3df79de2455587a7c5d3f` | `0d1bd4f6bedcb796c60f0e929527da20c646c597` |
| 4 | `feat/v2-intake-a` (PR #249) | `de5dfbe2cc11dacf8131f893b24ce92b08b8a1a0` | `fd318c9a745bd70dab392c6e56d20ba3010af104` |

بعد الدمج أزيلت الملفات المساعدة التي لم تعد مستخدمة، ثم ثُبّت سلوك معاينة تقريب العملة واختبارها في commits مستقلة:
- حذف `exchange_rates_data_section.dart` و`exchange_rate_editor_dialog_validation.dart`.
- تحديث اختبار/مساعد معاينة العملة لاختبار التنفيذ المختار وحذف Widget المعاينة القديم الذي لم يعد يستخدمه الإنتاج.
- رؤوس commits التنظيف/التثبيت: `aceb0427b4a6303b8999ef927499008c7dc7344a`, `639210d7c22cd85cd030e2d2cd1280a8820a7a2e`, `a256b5e6743eaf1ef17ad3501121edb6956e04d9`, `2654b9010e64774060c456a5a5b112c4c1ec526e`, `33841a062fdc51b922403f70038f66ea514ac974`, `96025e4031a43d4579e9a5265469d9af8bb9dfd2`, `c4ea8d25ff551f657159b6d4a622ed2a603b2e89`.

لم يتغير `vscode` أو `main`، ولم تُحذف أي فروع مصدر.

## 2. merge-base، الملفات المتغيرة، وتداخل المسارات

أظهر GitHub Compare أن merge-base لكل فرع مع `vscode` هو `fc8f2d9ba450d849842f5a1b58160ef0b8be990f`. أعداد الملفات المتغيرة: Picker 88، B 102، P4 19، A 173. القوائم الكاملة أدناه مأخوذة من مقارنة كل رأس مصدر مع `vscode`.

**تنبيه أداة مهم:** لم أتمكن من تشغيل أمر CLI الحرفي `git merge-base` أو `git merge-tree`: بيئة التنفيذ لا تحتوي على Dart/Flutter أو نسخة محلية للمستودع، ومحاولة clone فشلت لعدم توفر DNS. لذلك ما يلي هو merge-base من GitHub Compare، وتقاطعات مسارات التغيير بين الفروع الستة، مع فحص mergeability لطلبات التكامل المؤقتة؛ **ليست مخرجات فعلية لأمر `git merge-tree` ولا أدّعي أنها كذلك**. طلبات التكامل المؤقتة #256–#258 أظهرت `mergeable_state=dirty`، ولذلك أنشئت أشجار دمج يدوية مع الاحتفاظ برأسي المصدر كوالدين لكل merge commit، وحُسمت الملفات المشتركة وفق القرارات أدناه. ينبغي إعادة تشغيل `git merge-tree` محلياً قبل اعتماد الدمج النهائي إذا كان هذا الشرط الإجرائي إلزامياً.

### تقاطعات الملفات لكل زوج

- **picker-finance-costs-combined ↔ v2-intake-b (12)**: `docs/architecture/CORE_MAP.md`, `docs/architecture/CORE_TEST_COVERAGE.md`, `docs/architecture/CORE_USAGE.md`, `lib/app/app_di.dart`, `lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_price_form.dart`, `lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_pricing_dialogs.dart`, `lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog.dart`, `lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog.dart`, `lib/app/features/finance/exchange_rates/presentation/pages/exchange_rates/exchange_rates_list_config.dart`, `lib/app/localization/key_registry.dart`, `lib/app/shell/destinations.dart`, `test/architecture/catalog_lookup_kind_consistency_test.dart`
- **picker-finance-costs-combined ↔ print-p4 (6)**: `lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_price_form.dart`, `lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_pricing_dialogs.dart`, `lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog.dart`, `lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog.dart`, `lib/app/features/finance/exchange_rates/presentation/pages/exchange_rates/exchange_rates_list_config.dart`, `test/architecture/catalog_lookup_kind_consistency_test.dart`
- **picker-finance-costs-combined ↔ v2-intake-a (4)**: `lib/app/app_di.dart`, `lib/app/localization/key_registry.dart`, `test/architecture/catalog_lookup_kind_consistency_test.dart`, `test/routing/route_guards_test.dart`
- **v2-intake-b ↔ print-p4 (6)**: `lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_price_form.dart`, `lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_pricing_dialogs.dart`, `lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog.dart`, `lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog.dart`, `lib/app/features/finance/exchange_rates/presentation/pages/exchange_rates/exchange_rates_list_config.dart`, `test/architecture/catalog_lookup_kind_consistency_test.dart`
- **v2-intake-b ↔ v2-intake-a (6)**: `docs/backend/BACKEND_REQUESTS.md`, `lib/app/app_di.dart`, `lib/app/localization/key_registry.dart`, `lib/app/routing/app_go_router.dart`, `lib/app/routing/route_registry.dart`, `test/architecture/catalog_lookup_kind_consistency_test.dart`
- **print-p4 ↔ v2-intake-a (1)**: `test/architecture/catalog_lookup_kind_consistency_test.dart`

## 3. قرارات حل الملفات المشتركة

### 3.1 Picker ↔ B ↔ P4: العملات وأسعار الصرف والتسعير

- `exchange_rate_editor_dialog.dart`: اخترت تنفيذ B مع `exchange_rate_editor_dialog_logic.dart` (part `_logic`) وفق الافتراض المطلوب؛ لم أستخدم تقسيم P4 `_sections` ولا تقسيم Picker `_validation`. حُذف ملف التحقق القديم غير المستخدم.
- `currency_editor_dialog.dart`: اخترت نسخة B (289 سطراً، تحت حد 300) ومساعدها `dialogs/currency_rounding_preview.dart`. عدّلت اختبار المعاينة ليختبر هذا التنفيذ نفسه ويثبت ظهور قيمة الإدخال وقيمة التقريب لكل من halfUp/up/down؛ حُذف Widget المعاينة القديم غير المستخدم في الإنتاج. لم أستورد `currency_editor_dialog_builder.dart` من P4.
- `product_pricing_dialogs.dart`: نسختا Picker وB متطابقتان (141 سطراً)، فاحتُفظ بالنسخة المشتركة.
- `product_price_form.dart`: احتُفظ بنسخة B ذات State الخاصة `_ProductPriceFormState`؛ لم توجد مراجع خارجية إلى State العامة القديمة.
- `exchange_rates_list_config.dart`: احتُفظ بنسخة Picker (119 سطراً) لأنها تستعمل `exchange_rates_list_data_section.dart` وتُبقي قسم القائمة الموحد. لم أستورد `exchange_rates_list_helpers.dart` من P4 ولا ملف B القديم `exchange_rates_data_section.dart`.
- لم تُستورد ملفات المساعدة اليتيمة من النسخ غير المختارة: `exchange_rate_editor_dialog_sections.dart`, `exchange_rates_list_helpers.dart`, `currency_editor_dialog_builder.dart`.
- فحوص الحدود على النسخ المختارة: exchange editor 201 سطر، currency editor 289، product pricing dialogs 141، exchange list config 119. اختبار CRUD engine يحد القائمة بـ250 سطراً، وUI quality gate يحد ملفات العرض بـ300 سطر؛ لا حاجة لاستثناء جديد.

### 3.2 اختبار catalog lookup

احتُفظ بنسخة Picker التي تطبّع whitespace قبل فحص الإسقاطات، وتتحقق من كل `CatalogLookupKind` والأعمدة والترتيب وslug. تعديل A/B كان متعلقاً بتنسيق الأسطر لنفس الإسقاطات؛ لم تُحذف أي assertion ولم يُخفّف الاختبار.

### 3.3 ملفات الربط المشتركة

- `app_di.dart`: أُضيفت DI الخاصة بـA (System Settings, Org, Parties, Banks, Cashboxes, Financial Accounts) مع DI الخاصة بـB (Purchase Invoices) وPicker (Costs)، مع الحفاظ على ترتيب التهيئة.
- `key_registry.dart`: جُمعت مفاتيح Purchasing Invoice وPayment Voucher وCosts مع مفاتيح System Settings وOrg وParties وBanks وCashboxes وFinancial Accounts، مع الحفاظ على spreads وعدم إسقاط مجموعة.
- `destinations.dart`: احتُفظ بعناصر Costs من Picker وبوجهة Purchasing Invoice من B.
- `app_go_router.dart` و`route_registry.dart`: أضيفت مسارات A إلى مسارات B الموجودة، مع إبقاء فرع Purchasing Invoice.
- `route_guards_test.dart`: احتُفظ باكتشاف ملفات `_routes.dart` و`_route_items.dart` مع regex يقبل المسافات حول `=`; بذلك لا تُفقد ملفات route-items ولا ملفات A المتداخلة.
- `ui_quality_gate_test.dart` و`crud_screens_use_engine_test.dart`: لم أستورد استثناءات A للحدود؛ النسخ النهائية لا تحتوي استثناءات لهذه الملفات. لم أضف أي استثناء جديد.
- واجهة `CoreEntityPickerField` النهائية تتضمن `options/onChanged/selected/enabled/isLoading/loadError/onRetry/hasMore/onLoadMore/onSearchChanged` وغيرها، وهي الأسماء المستخدمة في حقول Bank/Cashbox/Financial Account/Party من A.

## 4. التحقق من Backend وmigrations

- لم تتغير ملفات `supabase/migrations` في أي من الفروع الأربعة.
- `docs/backend/DATA_MODEL.md` لم يتغير.
- دمج `BACKEND_REQUESTS.md` احتفظ بطلبات B-70..B-73 من B وأضاف B-74..B-75 من A؛ فحص التكرار أعطى ظهوراً واحداً لكل من B-70 وB-71 وB-72 وB-73 وB-74 وB-75.
- لم تُنفذ أي كتابة على Supabase ولم تُطبق migrations على قاعدة حية. تبقى طلبات Backend مفتوحة كما هي موثقة؛ لا تُعتبر هذه المهمة إغلاقاً لها.

## 5. Picker / Costs بعد الدمج

رأس PR #253 الحالي `56199ec9ba0af63be4a6fa64a716d52ad217a617` لديه تشغيلان ناجحان، أحدثهما #50507928331. كما أن اختبارات `costs_screen_test.dart` و`costs_history_screen_test.dart` تغطي 360/600/900/1200 مع RTL/LTR والثيم الفاتح/الداكن، واختبار السعر لديه مصفوفة responsive. أصلحت assertion تأكيد التخلص في اختبار محرر التكلفة، واحتفظت بالتغطية الحالية. لم يظهر في نطاق Picker عمل وظيفي أكبر يجب إكماله هنا؛ التحقق البصري الفعلي يبقى للمالك.

## 6. تنسيق Dart وCI

- لم أتمكن من تشغيل `dart format` أو `flutter analyze` محلياً لعدم وجود Dart/Flutter SDK في بيئة التنفيذ. تمت كتابة تعديلات الربط على نمط تنسيق Dart ومراجعة حدود الأسطر يدوياً؛ هذا **ليس بديلاً عن تشغيل formatter**.
- أصلحت أيضاً تداخل concurrency في `.github/workflows/flutter-ci.yml`: صار مفتاح المجموعة يتضمن نوع الحدث، فلا يلغي تشغيل PR تشغيل push على الرأس نفسه. هذا لا يتجاوز أي فحص ولا يلغي أي shard.
- تشغيل CI النهائي رقم `50512829556` (pull_request) ورقم `50512826093` (push) اكتمل كلاهما بنجاح على SHA `16a4c697662107187f94a4bfe6c17143284f8573`: Analyze، shards 0/5 إلى 4/5، وCI gate كلها `success` في التشغيلين.
- لم يتوفر Dart/Flutter SDK محلياً؛ لذلك لم أتمكن من تشغيل `dart format` محلياً. CI النهائي شغّل Analyze والاختبارات، لكنه لا يشغّل formatter.

## 7. فحص يدوي مطلوب من المالك

### 7.1 تشغيل التطبيق
1. استخدم بيئة Supabase اختبارية وملف الإعدادات/المتغيرات المعتمد للمشروع؛ لا تستخدم مفاتيح إنتاج في سجل أو تقرير.
2. شغّل `flutter pub get` ثم `flutter run` وفق جهاز/هدف المشروع.
3. سجّل الدخول بمستخدم اختبار، وتحقق من عدم ظهور أخطاء DI أو route resolution أو missing localization.
4. افتح Costs وCurrencies وExchange Rates وPrice Lists وPurchase Invoices وBanks وCashboxes وFinancial Accounts وParties وOrg وSystem Settings.
5. المتوقع: كل شاشة المسموح بها تظهر، وتُخفى الإجراءات غير المسموحة، ولا توجد صفحة بيضاء أو route مفقود.

### 7.2 الطباعة الفعلية — SENOR GTP-290B3 عبر COM
1. راجع `docs/testing/PRINT_PHYSICAL_CHECKLIST.md` كاملاً وسجّل رقم COM والمنفذ وإعدادات الطابعة المستخدمة.
2. صِل SENOR GTP-290B3، واختر منفذ COM الصحيح من إعدادات الطباعة المعتمدة.
3. اطبع اختبار اتصال/ورقة اختبار، ثم مستنداً جاهزاً للطباعة فقط.
4. تحقق من اتجاه الورق، عرض الطباعة، قص الورق، محاذاة النص، الأرقام العربية/اللاتينية، RTL/LTR، وعدم فقدان الحقول.
5. كرر بعد إعادة تشغيل التطبيق والطابعة.
6. المتوقع: لا تُرسل قوالب أو مستندات غير جاهزة؛ الطباعة الجاهزة فقط تعمل، والنتيجة تطابق المعاينة وPRINT_PHYSICAL_CHECKLIST. أرفق صورة/سجل النتيجة.

### 7.3 JWT للأدوار السبعة وERP16
1. استخدم حساب اختبار منفصلاً لكل واحد من الأدوار السبعة المعتمدة في مصفوفة الصلاحيات؛ لا تختبر باستخدام service-role.
2. لكل دور، اختبر قراءة كل مورد ضمن نطاق الفرع/المستودع، ثم عمليات الكتابة المسموحة فقط.
3. كرر كل عملية كتابة RPC بمستخدم غير مخول، ثم خارج نطاق الفرع/المستودع.
4. المتوقع: المسموح ينجح، وغير المسموح أو خارج النطاق يُرفض من الخادم بـERP16؛ إخفاء زر Flutter وحده لا يكفي.
5. اختبر أيضاً عدم تسرب التكلفة دون `costs.view`، وعدم كشف بيانات عبر Views ذات barrier/RLS.

### 7.4 Supabase migrations
1. قارن `supabase/migrations` بين `vscode` وفرع التكامل؛ لا توجد migrations جديدة في هذه الفروع.
2. شغّل `supabase migration list` على مشروع staging، وراجع أي migration معلقة مستقلة عن هذا الدمج.
3. لا تطبق شيئاً لهذا الدمج ما لم توجد migration معتمدة منفصلة ومراجعة من المالك؛ لا تنفذ SQL يدوياً لتعويض B-70..B-75.
4. المتوقع لهذا PR: لا schema changes ولا migration جديدة مطبقة؛ يظل backend debt موثقاً ومفتوحاً.

### 7.5 قبول بصري Responsive / RTL / LTR / Light / Dark
1. افتح كل شاشة من قائمة التشغيل أعلاه، بما فيها القوائم والحوار والتفاصيل.
2. كرر عند عروض 360 و600 و900 و1200 px.
3. في كل عرض اختبر RTL ثم LTR، والثيم الفاتح ثم الداكن.
4. تحقق من الجداول والبطاقات والفلاتر والحوار والـpicker والـsidebar والطباعة من عدم overflow أو clipping أو تداخل أزرار أو نصوص.
5. المتوقع: لا overflow أفقي غير مقصود، ولا عناصر مقصوصة، ولا انعكاس خاطئ لترتيب الأيقونات/النص، وتظل الأفعال متاحة حسب الصلاحية.
6. سجّل لقطات للشاشات الأربع × الاتجاهين × الثيمين، مع تحديد أي استثناء بصري وسبب قبوله.

## 8. حالة الفروع المصدر

لم تُحذف الفروع `integration/picker-finance-costs-combined`, `feat/v2-intake-b`, `feat/print-p4`, `feat/v2-intake-a`. لم يُدمج أي منها إلى `vscode` أو `main` مباشرة. طلب الدمج النهائي Draft منفصل إلى `vscode`.


## 9. قوائم الملفات المتغيرة لكل فرع

### picker-finance-costs-combined — 88 ملفاً

<details><summary>قائمة الملفات المتغيرة</summary>

- `docs/architecture/CORE_MAP.md`
- `docs/architecture/CORE_TEST_COVERAGE.md`
- `docs/architecture/CORE_USAGE.md`
- `docs/design/specs/CAT-05_costs.md`
- `docs/design/specs/CAT-07_master_data_common.md`
- `docs/archive/reports/CAT-05_COSTS_REPORT.md`
- `docs/archive/reports/ENTITY_PICKER_TEMPLATE_REPORT.md`
- `docs/archive/reports/PICKER_CONSOLIDATION_REPORT.md`
- `docs/ui/selection-components.md`
- `lib/app/app_di.dart`
- `lib/app/core/presentation/widgets/app_entity_picker/app_entity_picker_adapter.dart`
- `lib/app/core/presentation/widgets/app_lookup_picker/app_lookup_multi_panel.dart`
- `lib/app/core/presentation/widgets/app_lookup_picker/app_lookup_picker.dart`
- `lib/app/core/presentation/widgets/app_lookup_picker/app_lookup_picker_state.dart`
- `lib/app/features/catalog/attributes/presentation/widgets/attribute_editor_lookup_fields.dart`
- `lib/app/features/catalog/product_types/presentation/dialogs/product_type_size_system_picker.dart`
- `lib/app/features/catalog/products/details/pickers/presentation/pickers.dart`
- `lib/app/features/catalog/products/details/pickers/presentation/widgets/README.md`
- `lib/app/features/catalog/products/details/pickers/presentation/widgets/category_selection_picker.dart`
- `lib/app/features/catalog/products/details/pickers/presentation/widgets/lookup_filter_bar.dart`
- `lib/app/features/catalog/products/details/pickers/presentation/widgets/lookup_multi_picker.dart`
- `lib/app/features/catalog/products/details/pickers/presentation/widgets/lookup_single_picker.dart`
- `lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_price_form.dart`
- `lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_pricing_dialogs.dart`
- `lib/app/features/costs/data/costs_endpoints.dart`
- `lib/app/features/costs/data/costs_remote_data_source.dart`
- `lib/app/features/costs/data/costs_repository_impl.dart`
- `lib/app/features/costs/di/costs_di.dart`
- `lib/app/features/costs/domain/cost_adjustment.dart`
- `lib/app/features/costs/domain/cost_change_preview.dart`
- `lib/app/features/costs/domain/cost_currency.dart`
- `lib/app/features/costs/domain/cost_entry.dart`
- `lib/app/features/costs/domain/cost_input_validator.dart`
- `lib/app/features/costs/domain/costs_history_query.dart`
- `lib/app/features/costs/domain/costs_query.dart`
- `lib/app/features/costs/domain/costs_repository.dart`
- `lib/app/features/costs/presentation/cost_editor_dialog.dart`
- `lib/app/features/costs/presentation/costs_history_screen.dart`
- `lib/app/features/costs/presentation/costs_screen.dart`
- `lib/app/features/costs/presentation/cubit/costs_form_cubit.dart`
- `lib/app/features/costs/presentation/cubit/costs_history_cubit.dart`
- `lib/app/features/costs/presentation/cubit/costs_list_cubit.dart`
- `lib/app/features/costs/presentation/cubit/costs_list_effect.dart`
- `lib/app/features/costs/presentation/localization/costs_keys.dart`
- `lib/app/features/costs/presentation/routing/costs_go_routes.dart`
- `lib/app/features/costs/presentation/routing/costs_route_items.dart`
- `lib/app/features/costs/presentation/routing/costs_routes.dart`
- `lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog.dart`
- `lib/app/features/finance/currencies/presentation/localization/currencies_keys.dart`
- `lib/app/features/finance/currencies/presentation/widgets/currency_rounding_preview.dart`
- `lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog.dart`
- `lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_validation.dart`
- `lib/app/features/finance/exchange_rates/presentation/localization/exchange_rates_keys.dart`
- `lib/app/features/finance/exchange_rates/presentation/pages/exchange_rates/exchange_rates_list_config.dart`
- `lib/app/features/finance/exchange_rates/presentation/widgets/exchange_rate_created_by.dart`
- `lib/app/features/finance/exchange_rates/presentation/widgets/exchange_rate_equation.dart`
- `lib/app/features/finance/exchange_rates/presentation/widgets/exchange_rates_list_data_section.dart`
- `lib/app/features/pricing/presentation/routing/pricing_go_routes.dart`
- `lib/app/features/pricing/presentation/routing/pricing_routes.dart`
- `lib/app/features/pricing/price_lists/presentation/price_list_editor_dialog.dart`
- `lib/app/features/pricing/price_rules/presentation/pricing_rule_v2_editor_sections.dart`
- `lib/app/features/pricing/shared/presentation/pricing_filter_pickers.dart`
- `lib/app/localization/key_registry.dart`
- `lib/app/shell/destinations.dart`
- `test/architecture/catalog_lookup_kind_consistency_test.dart`
- `test/architecture/legacy_lookup_wrapper_usage_test.dart`
- `test/core/presentation/widgets/app_lookup_picker_test.dart`
- `test/features/catalog/attributes/presentation/attribute_editor_dialog_test.dart`
- `test/features/catalog/product_types/presentation/dialogs/product_type_size_system_picker_test.dart`
- `test/features/catalog/products/details/pickers/lookup_picker_widgets_test.dart`
- `test/features/costs/data/costs_remote_data_source_test.dart`
- `test/features/costs/data/costs_repository_impl_test.dart`
- `test/features/costs/domain/cost_adjustment_currency_test.dart`
- `test/features/costs/domain/cost_entry_test.dart`
- `test/features/costs/domain/cost_input_validator_test.dart`
- `test/features/costs/domain/costs_history_query_test.dart`
- `test/features/costs/domain/costs_query_test.dart`
- `test/features/costs/presentation/cost_editor_dialog_test.dart`
- `test/features/costs/presentation/costs_form_cubit_test.dart`
- `test/features/costs/presentation/costs_history_screen_test.dart`
- `test/features/costs/presentation/costs_list_history_cubit_test.dart`
- `test/features/costs/presentation/costs_screen_test.dart`
- `test/features/finance/currencies/presentation/dialogs/currency_editor_dialog_test.dart`
- `test/features/finance/exchange_rates/presentation/widgets/exchange_rate_equation_test.dart`
- `test/features/pricing/price_list_editor_responsive_test.dart`
- `test/features/pricing/pricing_filter_pickers_test.dart`
- `test/features/pricing/pricing_routes_and_sidebar_test.dart`
- `test/routing/route_guards_test.dart`

</details>

### v2-intake-b — 102 ملفاً

<details><summary>قائمة الملفات المتغيرة</summary>

- `docs/architecture/CORE_MAP.md`
- `docs/architecture/CORE_TEST_COVERAGE.md`
- `docs/architecture/CORE_USAGE.md`
- `docs/backend/BACKEND_REQUESTS.md`
- `docs/design/specs/V2_PAYMENTS.md`
- `docs/design/specs/V2_PURCHASE_INVOICES.md`
- `docs/archive/reports/V2_INTAKE_B_STATUS.md`
- `docs/implementation/v2_payments/field-coverage.md`
- `docs/implementation/v2_payments/integration-impact.md`
- `docs/implementation/v2_purchasing_invoices/field-coverage.md`
- `docs/implementation/v2_purchasing_invoices/integration-impact.md`
- `lib/app/app_di.dart`
- `lib/app/core/presentation/widgets/allocation_table/allocation_table.dart`
- `lib/app/core/presentation/widgets/balance_strip/balance_strip.dart`
- `lib/app/core/presentation/widgets/status_stepper/status_stepper.dart`
- `lib/app/core/presentation/widgets/sticky_summary_bar/sticky_summary_bar.dart`
- `lib/app/core/presentation/widgets/variant_matrix_entry/variant_matrix_entry.dart`
- `lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_price_form.dart`
- `lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_pricing_dialogs.dart`
- `lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog.dart`
- `lib/app/features/finance/currencies/presentation/dialogs/currency_rounding_preview.dart`
- `lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog.dart`
- `lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_logic.dart`
- `lib/app/features/finance/exchange_rates/presentation/pages/exchange_rates/exchange_rates_data_section.dart`
- `lib/app/features/finance/exchange_rates/presentation/pages/exchange_rates/exchange_rates_list_config.dart`
- `lib/app/features/finance/payments/data/datasources/payment_vouchers_remote_data_source.dart`
- `lib/app/features/finance/payments/data/datasources/payment_vouchers_remote_data_source_impl.dart`
- `lib/app/features/finance/payments/data/models/payment_voucher_model.dart`
- `lib/app/features/finance/payments/data/payment_vouchers_endpoint.dart`
- `lib/app/features/finance/payments/data/repositories/payment_vouchers_repository_impl.dart`
- `lib/app/features/finance/payments/di/payment_vouchers_di.dart`
- `lib/app/features/finance/payments/domain/advance_application_draft.dart`
- `lib/app/features/finance/payments/domain/payment_allocation_plan.dart`
- `lib/app/features/finance/payments/domain/payment_reference_data.dart`
- `lib/app/features/finance/payments/domain/payment_voucher.dart`
- `lib/app/features/finance/payments/domain/payment_voucher_draft.dart`
- `lib/app/features/finance/payments/domain/payment_voucher_list_query.dart`
- `lib/app/features/finance/payments/domain/payment_vouchers_repository.dart`
- `lib/app/features/finance/payments/presentation/cubit/payment_vouchers_list_cubit.dart`
- `lib/app/features/finance/payments/presentation/localization/payment_voucher_keys.dart`
- `lib/app/features/purchasing/invoices/data/datasources/purchase_invoice_query_parameters.dart`
- `lib/app/features/purchasing/invoices/data/datasources/purchase_invoice_reference_remote_data_source.dart`
- `lib/app/features/purchasing/invoices/data/datasources/purchase_invoices_remote_data_source.dart`
- `lib/app/features/purchasing/invoices/data/datasources/purchase_invoices_remote_data_source_impl.dart`
- `lib/app/features/purchasing/invoices/data/models/purchase_invoice_model.dart`
- `lib/app/features/purchasing/invoices/data/models/purchase_invoice_reference_models.dart`
- `lib/app/features/purchasing/invoices/data/models/purchase_invoice_save_exception.dart`
- `lib/app/features/purchasing/invoices/data/purchase_invoice_reference_endpoints.dart`
- `lib/app/features/purchasing/invoices/data/purchase_invoices_endpoint.dart`
- `lib/app/features/purchasing/invoices/data/repositories/purchase_invoice_reference_repository_impl.dart`
- `lib/app/features/purchasing/invoices/data/repositories/purchase_invoices_repository_impl.dart`
- `lib/app/features/purchasing/invoices/di/purchase_invoices_di.dart`
- `lib/app/features/purchasing/invoices/domain/approved_exchange_rate.dart`
- `lib/app/features/purchasing/invoices/domain/purchase_invoice.dart`
- `lib/app/features/purchasing/invoices/domain/purchase_invoice_access.dart`
- `lib/app/features/purchasing/invoices/domain/purchase_invoice_amounts.dart`
- `lib/app/features/purchasing/invoices/domain/purchase_invoice_draft.dart`
- `lib/app/features/purchasing/invoices/domain/purchase_invoice_line_changes.dart`
- `lib/app/features/purchasing/invoices/domain/purchase_invoice_list_query.dart`
- `lib/app/features/purchasing/invoices/domain/purchase_invoice_preview.dart`
- `lib/app/features/purchasing/invoices/domain/purchase_invoice_reference_data.dart`
- `lib/app/features/purchasing/invoices/domain/purchase_invoice_reference_repository.dart`
- `lib/app/features/purchasing/invoices/domain/purchase_invoice_save_failure.dart`
- `lib/app/features/purchasing/invoices/domain/purchase_invoices_repository.dart`
- `lib/app/features/purchasing/invoices/domain/purchase_supplier_defaults.dart`
- `lib/app/features/purchasing/invoices/presentation/cubit/purchase_invoice_editor_cubit.dart`
- `lib/app/features/purchasing/invoices/presentation/cubit/purchase_invoice_editor_state.dart`
- `lib/app/features/purchasing/invoices/presentation/cubit/purchase_invoices_list_cubit.dart`
- `lib/app/features/purchasing/invoices/presentation/localization/purchasing_invoice_keys.dart`
- `lib/app/features/purchasing/invoices/presentation/matrix/purchase_variant_matrix.dart`
- `lib/app/features/purchasing/invoices/presentation/pages/purchase_invoice_details_screen.dart`
- `lib/app/features/purchasing/invoices/presentation/pages/purchase_invoices_screen.dart`
- `lib/app/features/purchasing/invoices/presentation/purchase_invoices_list_config.dart`
- `lib/app/features/purchasing/invoices/presentation/routing/purchase_invoices_go_routes.dart`
- `lib/app/features/purchasing/invoices/presentation/routing/purchase_invoices_routes.dart`
- `lib/app/features/purchasing/invoices/presentation/widgets/purchase_invoice_filters.dart`
- `lib/app/features/purchasing/invoices/presentation/widgets/purchase_invoice_read_view.dart`
- `lib/app/features/purchasing/invoices/presentation/widgets/purchase_invoice_values.dart`
- `lib/app/localization/key_registry.dart`
- `lib/app/routing/app_go_router.dart`
- `lib/app/routing/route_registry.dart`
- `lib/app/shell/destinations.dart`
- `test/architecture/catalog_lookup_kind_consistency_test.dart`
- `test/core/presentation/widgets/v2_intake_core_components_test.dart`
- `test/features/finance/payments/payment_allocation_plan_test.dart`
- `test/features/finance/payments/payment_voucher_draft_test.dart`
- `test/features/finance/payments/payment_voucher_model_test.dart`
- `test/features/purchasing/purchase_invoice_access_test.dart`
- `test/features/purchasing/purchase_invoice_amounts_test.dart`
- `test/features/purchasing/purchase_invoice_draft_test.dart`
- `test/features/purchasing/purchase_invoice_editor_cubit_test.dart`
- `test/features/purchasing/purchase_invoice_line_changes_test.dart`
- `test/features/purchasing/purchase_invoice_model_supplier_test.dart`
- `test/features/purchasing/purchase_invoice_model_test.dart`
- `test/features/purchasing/purchase_invoice_preview_test.dart`
- `test/features/purchasing/purchase_invoice_query_parameters_test.dart`
- `test/features/purchasing/purchase_invoice_read_view_test.dart`
- `test/features/purchasing/purchase_invoice_reference_test.dart`
- `test/features/purchasing/purchase_invoice_save_test.dart`
- `test/features/purchasing/purchase_invoices_list_cubit_test.dart`
- `test/features/purchasing/purchase_supplier_defaults_test.dart`
- `test/features/purchasing/purchase_variant_matrix_test.dart`

</details>

### print-p4 — 19 ملفاً

<details><summary>قائمة الملفات المتغيرة</summary>

- `docs/archive/reports/PRINT_P4_FINAL_REPORT.md`
- `docs/archive/reports/PRINT_P4_PROGRESS_REPORT.md`
- `docs/testing/PRINT_PHYSICAL_CHECKLIST.md`
- `lib/app/core/localization/keys/print_template_keys.dart`
- `lib/app/core/platform/print/application/print_document_service.dart`
- `lib/app/core/platform/print/render/print_template_renderer.dart`
- `lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_price_form.dart`
- `lib/app/features/catalog/products/details/pricing/presentation/dialogs/product_pricing_dialogs.dart`
- `lib/app/features/catalog/products/details/print/presentation/print_panel.part.dart`
- `lib/app/features/catalog/products/details/print/presentation/print_tab_cubit.dart`
- `lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog.dart`
- `lib/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog_builder.dart`
- `lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog.dart`
- `lib/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog_sections.dart`
- `lib/app/features/finance/exchange_rates/presentation/pages/exchange_rates/exchange_rates_list_config.dart`
- `lib/app/features/finance/exchange_rates/presentation/pages/exchange_rates/exchange_rates_list_helpers.dart`
- `test/architecture/catalog_lookup_kind_consistency_test.dart`
- `test/core/platform/print/print_template_renderer_test.dart`
- `test/features/catalog/products/details/print/print_tab_test.dart`

</details>

### v2-intake-a — 173 ملفاً

<details><summary>قائمة الملفات المتغيرة</summary>

- `docs/OPEN_DECISIONS.md`
- `docs/backend/BACKEND_REQUESTS.md`
- `docs/design/specs/V2_BANKS.md`
- `docs/design/specs/V2_CASHBOXES.md`
- `docs/design/specs/V2_FINANCIAL_ACCOUNTS.md`
- `docs/design/specs/V2_ORG.md`
- `docs/design/specs/V2_PARTIES.md`
- `docs/design/specs/V2_SYSTEM_SETTINGS.md`
- `docs/archive/reports/V2_INTAKE_A_STATUS.md`
- `docs/implementation/v2_intake_a/banks_field_coverage.md`
- `docs/implementation/v2_intake_a/banks_integration_impact.md`
- `docs/implementation/v2_intake_a/cashboxes_field_coverage.md`
- `docs/implementation/v2_intake_a/cashboxes_integration_impact.md`
- `docs/implementation/v2_intake_a/financial_accounts_field_coverage.md`
- `docs/implementation/v2_intake_a/financial_accounts_integration_impact.md`
- `docs/implementation/v2_intake_a/org_branches_warehouses_coverage.md`
- `docs/implementation/v2_intake_a/org_integration_impact.md`
- `docs/implementation/v2_intake_a/parties_field_coverage.md`
- `docs/implementation/v2_intake_a/parties_integration_impact.md`
- `docs/implementation/v2_intake_a/system_settings_field_coverage.md`
- `docs/implementation/v2_intake_a/system_settings_integration_impact.md`
- `lib/app/app_di.dart`
- `lib/app/features/finance/banks/data/bank_mapping.dart`
- `lib/app/features/finance/banks/data/bank_queries.dart`
- `lib/app/features/finance/banks/data/banks_remote.dart`
- `lib/app/features/finance/banks/data/banks_repository_impl.dart`
- `lib/app/features/finance/banks/di/banks_di.dart`
- `lib/app/features/finance/banks/domain/bank_models.dart`
- `lib/app/features/finance/banks/domain/banks_failure_keys.dart`
- `lib/app/features/finance/banks/domain/banks_repository.dart`
- `lib/app/features/finance/banks/presentation/bank_access.dart`
- `lib/app/features/finance/banks/presentation/bank_accounts_list_config.dart`
- `lib/app/features/finance/banks/presentation/bank_keys.dart`
- `lib/app/features/finance/banks/presentation/bank_list_controls.dart`
- `lib/app/features/finance/banks/presentation/bank_list_cubits.dart`
- `lib/app/features/finance/banks/presentation/banks_list_config.dart`
- `lib/app/features/finance/banks/presentation/dialogs/bank_account_editor.dart`
- `lib/app/features/finance/banks/presentation/dialogs/bank_editor.dart`
- `lib/app/features/finance/banks/presentation/pages/banks_page.dart`
- `lib/app/features/finance/banks/presentation/routing/banks_go_routes.dart`
- `lib/app/features/finance/banks/presentation/routing/banks_routes.dart`
- `lib/app/features/finance/banks/presentation/widgets/bank_reference_picker.dart`
- `lib/app/features/finance/cashboxes/data/cashbox_mapping.dart`
- `lib/app/features/finance/cashboxes/data/cashbox_queries.dart`
- `lib/app/features/finance/cashboxes/data/cashboxes_remote.dart`
- `lib/app/features/finance/cashboxes/data/cashboxes_repository_impl.dart`
- `lib/app/features/finance/cashboxes/di/cashboxes_di.dart`
- `lib/app/features/finance/cashboxes/domain/cashbox_models.dart`
- `lib/app/features/finance/cashboxes/domain/cashboxes_failure_keys.dart`
- `lib/app/features/finance/cashboxes/domain/cashboxes_repository.dart`
- `lib/app/features/finance/cashboxes/presentation/cashbox_access.dart`
- `lib/app/features/finance/cashboxes/presentation/cashbox_currencies_list_config.dart`
- `lib/app/features/finance/cashboxes/presentation/cashbox_keys.dart`
- `lib/app/features/finance/cashboxes/presentation/cashbox_list_controls.dart`
- `lib/app/features/finance/cashboxes/presentation/cashbox_list_cubits.dart`
- `lib/app/features/finance/cashboxes/presentation/cashboxes_list_config.dart`
- `lib/app/features/finance/cashboxes/presentation/dialogs/cashbox_currency_editor.dart`
- `lib/app/features/finance/cashboxes/presentation/dialogs/cashbox_editor.dart`
- `lib/app/features/finance/cashboxes/presentation/pages/cashboxes_page.dart`
- `lib/app/features/finance/cashboxes/presentation/routing/cashboxes_go_routes.dart`
- `lib/app/features/finance/cashboxes/presentation/routing/cashboxes_routes.dart`
- `lib/app/features/finance/cashboxes/presentation/widgets/cashbox_reference_picker.dart`
- `lib/app/features/finance/financial_accounts/data/financial_account_mapping.dart`
- `lib/app/features/finance/financial_accounts/data/financial_account_queries.dart`
- `lib/app/features/finance/financial_accounts/data/financial_accounts_remote.dart`
- `lib/app/features/finance/financial_accounts/data/financial_accounts_repository_impl.dart`
- `lib/app/features/finance/financial_accounts/di/financial_accounts_di.dart`
- `lib/app/features/finance/financial_accounts/domain/financial_account_models.dart`
- `lib/app/features/finance/financial_accounts/domain/financial_accounts_failure_keys.dart`
- `lib/app/features/finance/financial_accounts/domain/financial_accounts_repository.dart`
- `lib/app/features/finance/financial_accounts/presentation/dialogs/financial_account_editor.dart`
- `lib/app/features/finance/financial_accounts/presentation/financial_account_access.dart`
- `lib/app/features/finance/financial_accounts/presentation/financial_account_keys.dart`
- `lib/app/features/finance/financial_accounts/presentation/financial_account_list_controls.dart`
- `lib/app/features/finance/financial_accounts/presentation/financial_accounts_cubit.dart`
- `lib/app/features/finance/financial_accounts/presentation/financial_accounts_list_config.dart`
- `lib/app/features/finance/financial_accounts/presentation/pages/financial_accounts_page.dart`
- `lib/app/features/finance/financial_accounts/presentation/routing/financial_accounts_go_routes.dart`
- `lib/app/features/finance/financial_accounts/presentation/routing/financial_accounts_routes.dart`
- `lib/app/features/finance/financial_accounts/presentation/widgets/financial_account_row_view.dart`
- `lib/app/features/finance/financial_accounts/presentation/widgets/financial_reference_picker.dart`
- `lib/app/features/home/presentation/localization/home_keys.dart`
- `lib/app/features/home/presentation/model/dashboard_card_definition.dart`
- `lib/app/features/home/presentation/pages/home_screen.dart`
- `lib/app/features/org/data/org_endpoints.dart`
- `lib/app/features/org/data/org_remote.dart`
- `lib/app/features/org/data/org_repository_impl.dart`
- `lib/app/features/org/di/org_di.dart`
- `lib/app/features/org/domain/org_failure_keys.dart`
- `lib/app/features/org/domain/org_models.dart`
- `lib/app/features/org/domain/org_repository.dart`
- `lib/app/features/org/presentation/dialogs/branch_editor.dart`
- `lib/app/features/org/presentation/dialogs/org_editor_helpers.dart`
- `lib/app/features/org/presentation/dialogs/warehouse_editor.dart`
- `lib/app/features/org/presentation/org_cubit.dart`
- `lib/app/features/org/presentation/org_go_routes.dart`
- `lib/app/features/org/presentation/org_keys.dart`
- `lib/app/features/org/presentation/org_screen.dart`
- `lib/app/features/org/presentation/routing/org_routes.dart`
- `lib/app/features/org/presentation/widgets/org_query_controls.dart`
- `lib/app/features/org/presentation/widgets/warehouse_section.dart`
- `lib/app/features/parties/data/parties_endpoints.dart`
- `lib/app/features/parties/data/parties_remote.dart`
- `lib/app/features/parties/data/parties_repository_impl.dart`
- `lib/app/features/parties/data/party_mapping.dart`
- `lib/app/features/parties/data/party_queries.dart`
- `lib/app/features/parties/di/parties_di.dart`
- `lib/app/features/parties/domain/parties_repository.dart`
- `lib/app/features/parties/domain/party_children.dart`
- `lib/app/features/parties/domain/party_failure_keys.dart`
- `lib/app/features/parties/domain/party_models.dart`
- `lib/app/features/parties/presentation/dialogs/address_editor.dart`
- `lib/app/features/parties/presentation/dialogs/supplier_note_editor.dart`
- `lib/app/features/parties/presentation/pages/party_detail_page.dart`
- `lib/app/features/parties/presentation/pages/party_list_page.dart`
- `lib/app/features/parties/presentation/party_access.dart`
- `lib/app/features/parties/presentation/party_detail_cubit.dart`
- `lib/app/features/parties/presentation/party_detail_state.dart`
- `lib/app/features/parties/presentation/party_keys.dart`
- `lib/app/features/parties/presentation/party_list_config.dart`
- `lib/app/features/parties/presentation/party_list_cubit.dart`
- `lib/app/features/parties/presentation/party_lookup_cubit.dart`
- `lib/app/features/parties/presentation/routing/parties_go_routes.dart`
- `lib/app/features/parties/presentation/routing/parties_routes.dart`
- `lib/app/features/parties/presentation/widgets/party_balance_view.dart`
- `lib/app/features/parties/presentation/widgets/party_children_section.dart`
- `lib/app/features/parties/presentation/widgets/party_editor_fields.dart`
- `lib/app/features/parties/presentation/widgets/party_editor_sections.dart`
- `lib/app/features/parties/presentation/widgets/party_lookup_field.dart`
- `lib/app/features/parties/presentation/widgets/party_role_editor.dart`
- `lib/app/features/system_settings/data/datasources/system_settings_remote_data_source.dart`
- `lib/app/features/system_settings/data/datasources/system_settings_remote_data_source_impl.dart`
- `lib/app/features/system_settings/data/models/system_setting_model.dart`
- `lib/app/features/system_settings/data/repositories/system_settings_repository_impl.dart`
- `lib/app/features/system_settings/data/system_settings_endpoint.dart`
- `lib/app/features/system_settings/di/system_settings_di.dart`
- `lib/app/features/system_settings/domain/entity/system_setting.dart`
- `lib/app/features/system_settings/domain/entity/system_setting_draft.dart`
- `lib/app/features/system_settings/domain/entity/system_settings_query.dart`
- `lib/app/features/system_settings/domain/failures/system_settings_failure_keys.dart`
- `lib/app/features/system_settings/domain/failures/system_settings_failures.dart`
- `lib/app/features/system_settings/domain/repositories/system_settings_repository.dart`
- `lib/app/features/system_settings/domain/usecase/get_opening_readiness_use_case.dart`
- `lib/app/features/system_settings/domain/usecase/get_system_settings_use_case.dart`
- `lib/app/features/system_settings/domain/usecase/save_system_setting_use_case.dart`
- `lib/app/features/system_settings/presentation/cubit/system_settings_cubit.dart`
- `lib/app/features/system_settings/presentation/cubit/system_settings_state.dart`
- `lib/app/features/system_settings/presentation/localization/system_settings_keys.dart`
- `lib/app/features/system_settings/presentation/pages/system_settings_screen.dart`
- `lib/app/features/system_settings/presentation/routing/system_settings_go_routes.dart`
- `lib/app/features/system_settings/presentation/routing/system_settings_routes.dart`
- `lib/app/localization/key_registry.dart`
- `lib/app/routing/app_go_router.dart`
- `lib/app/routing/route_registry.dart`
- `test/architecture/catalog_lookup_kind_consistency_test.dart`
- `test/architecture/crud_screens_use_engine_test.dart`
- `test/architecture/feature_imports_test.dart`
- `test/architecture/ui_quality_gate_test.dart`
- `test/features/finance/banks/bank_list_cubits_test.dart`
- `test/features/finance/banks/banks_repository_test.dart`
- `test/features/finance/banks/banks_responsive_test.dart`
- `test/features/finance/cashboxes/cashboxes_repository_test.dart`
- `test/features/finance/cashboxes/cashboxes_responsive_test.dart`
- `test/features/finance/financial_accounts/financial_accounts_repository_test.dart`
- `test/features/finance/financial_accounts/financial_accounts_screen_test.dart`
- `test/features/org/org_cubit_test.dart`
- `test/features/org/org_models_test.dart`
- `test/features/parties/party_cubit_test.dart`
- `test/features/parties/party_models_test.dart`
- `test/features/parties/party_save_test.dart`
- `test/features/system_settings/system_setting_model_test.dart`
- `test/features/system_settings/system_settings_repository_test.dart`
- `test/routing/route_guards_test.dart`

</details>

## الدفعة الثانية — دمج #260 ثم #261 (2026-12-19)

### الرأس والمعايير قبل الدمج

- PR #259 (Draft إلى vscode) رأسه عند البدء `1e7a8c28d3c2c2dbd6243ab57edfb0ebd5b3a092`؛ بقي دون تعديل. أنشئ `integration/v2-intake-print-picker-combined-2` منه.
- #260 `feat/print-p4-1-settings-images-templates`: رأس `bdce5e611812f7282696ae03dcbf665cd27f54ec` مطابق لتشغيل push [50543865222](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50543865222)، Analyze + shards 0–4 + CI gate كلها success على SHA نفسه.
- #261 `feat/v2-intake-a5-a7-finance-reasons-balances-statements`: رأس `79ac3a266db9bc4f185c7c838168fd586dacb36b` مطابق لتشغيل push [50540969015](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50540969015)، Analyze + shards 0–4 + CI gate كلها success على SHA نفسه.
- merge-base الحقيقي لكل مقارنة (رأس #259 مع #260، ثم رأس الدمج الأول مع #261) = `a1102228c81147c121d6473d231b204b2678b91f`، مؤكد من GitHub compare API؛ الأول 40 ملفاً متغيراً، الثاني 22. المجلد المحلي ليس clone مصادقاً؛ أُعيد بناء trial graph محدود إلى اتحاد 86 مساراً تغيرت بين الرؤوس الثلاثة والأساس، وتحققت SHA-1 لـ127 blob قبل git merge-base وgit merge على اللقطات المحلية المطابقة. اتحاد الأشجار الكاملة أكد عدم وجود أي مسار متغير آخر؛ SHA اللقطات المحلية ليست SHA المستودع. الرفع عبر GitHub tree/commit مع الوالدين الحقيقيين وبـref lease دون force.

### 1. #260 — Print P4.1

- merge-base: `a1102228c81147c121d6473d231b204b2678b91f`، 40 ملفاً متغيراً؛ تجربة git merge --no-ff نجحت دون تعارض. Merge commit الفعلي: `240ae2412f2d20eeef6dd3c327cbc39b1a330084` (الوالدان #259 ثم رأس #260).
- حفظت جميع الـ40 blob من الفرع كما هي، بما فيها الاختبارات. لم ينتظر الدمج الثاني نتيجة CI لهذه المرحلة.
- app_go_router يضيف PrinterSettingsCubit provider وPrintRoutes.templates/menu، وPrintRoutes.all يسجل المسارين. ترتيب sidebar لم يتغير عن #259. PrintTemplateKeys مسجل مسبقاً في key_registry؛ زاد من 68 إلى 93 قيمة (+25). فحص ساكن لمفاتيح المصدر المسجلة: 109 enums، من 3826 إلى 3851 مفتاحاً، بلا تكرار مكتشف. اختبار key_registry الحقيقي في CI؛ لا تغيير لتوقعاته.
- المنفذ: validator/device catalog/PrintImageElement/codec v2، وكود PrinterSettingsCubit/أخطاء القراءة واختبار تغيير الجهاز وWeb Serial وشاشة القوالب وصلاحيتها موجودة بالفعل؛ تبقى بنود القبول البصري والمادي والمراجعة النهائية كما في INTEGRATION_REMAINING. لا تنفيذ جديد في هذه العملية.

<details>
<summary>ملفات #260 المتغيرة عن merge-base (40)</summary>

- `docs/backend/BACKEND_REQUESTS.md`
- `docs/backend/PRINT_TEMPLATES_BACKEND.md`
- `docs/implementation/INTEGRATION_REMAINING.md`
- `docs/archive/reports/PRINT_P4_FINAL_REPORT.md`
- `docs/archive/reports/PRINT_P4_PROGRESS_REPORT.md`
- `lib/app/core/localization/keys/print_template_keys.dart`
- `lib/app/core/platform/print/device/printer_device_catalog.dart`
- `lib/app/core/platform/print/device/printer_role_settings.dart`
- `lib/app/core/platform/print/device/printer_settings_validator.dart`
- `lib/app/core/platform/print/print.dart`
- `lib/app/core/platform/print/print_di.dart`
- `lib/app/core/platform/print/render/print_template_renderer.dart`
- `lib/app/core/platform/print/template/print_image_asset_loader.dart`
- `lib/app/core/platform/print/template/print_template.dart`
- `lib/app/core/platform/print/template/print_template_codec.dart`
- `lib/app/core/platform/print/template/print_template_limits.dart`
- `lib/app/core/platform/print/transport/serial/serial_print_transport.dart`
- `lib/app/features/catalog/products/details/print/domain/product_print_fields.dart`
- `lib/app/features/print_templates/di/print_templates_di.dart`
- `lib/app/features/print_templates/domain/print_template_query.dart`
- `lib/app/features/print_templates/presentation/cubit/print_templates_list_cubit.dart`
- `lib/app/features/print_templates/presentation/cubit/printer_settings_cubit.dart`
- `lib/app/features/print_templates/presentation/print_settings_screen.dart`
- `lib/app/features/print_templates/presentation/print_template_editor_dialog.dart`
- `lib/app/features/print_templates/presentation/print_templates_list_config.dart`
- `lib/app/features/print_templates/presentation/print_templates_management_screen.dart`
- `lib/app/features/print_templates/presentation/routing/print_templates_routes.dart`
- `lib/app/routing/app_go_router.dart`
- `test/core/platform/print/print_image_asset_loader_test.dart`
- `test/core/platform/print/print_template_codec_test.dart`
- `test/core/platform/print/print_template_renderer_test.dart`
- `test/core/platform/print/print_test_fakes.dart`
- `test/core/platform/print/printer_device_catalog_test.dart`
- `test/core/platform/print/printer_role_settings_test.dart`
- `test/features/catalog/products/details/print/print_tab_test.dart`
- `test/features/catalog/products/details/print/product_print_fields_test.dart`
- `test/features/print_templates/data/print_template_remote_data_source_test.dart`
- `test/features/print_templates/print_templates_list_cubit_test.dart`
- `test/features/print_templates/print_templates_screen_responsive_test.dart`
- `test/features/print_templates/printer_settings_cubit_test.dart`

</details>

### 2. #261 — A5–A7

- merge-base الحقيقي بعد الدمج الأول: `a1102228c81147c121d6473d231b204b2678b91f`؛ 22 ملفاً. تجربة git merge --no-commit --no-ff كشفت تعارضين محتوى فقط: `docs/backend/BACKEND_REQUESTS.md` و`docs/implementation/INTEGRATION_REMAINING.md`.
- BACKEND_REQUESTS: أضيف نص B-76 (تنظيف أصول صور الطباعة) ثم نص A-76 (نطاق الفروع ودلالة أرصدة الأطراف والحسابات) كاملاً. تحقق تطابق كل قسم مع نص فرعه؛ كل عنوان مرة واحدة، دون تغيير الترقيم.
- INTEGRATION_REMAINING: جمع طرفي التعارض، وحفظ تاريخ تقدّم A، وتحديث جداول A5/A6/A7 وPrint P4.1 وبنود القبول. B-1 خارج الدفعة الثانية؛ لم يُستورد فرع B-1 جديد، ومكونات B1 Core التاريخية من #259 محفوظة. لا تعديل على V2_INTAKE_A_STATUS.md بعد اختيار blob الفرع؛ V2_INTAKE_B_STATUS.md محفوظ من الأساس.
- لا تعارض في app_di/key_registry/destinations/route_registry/finance_go_routes (تغييرات A وحده) ولا app_go_router (تغييرات الطباعة وحدها). لا حذف أو إعادة كتابة كود. initFinanceMasterDI مسجل، FinanceMasterRoutes.all مسجل، GoRoute لقسم categories-reasons مضاف، وFinanceMasterKeys.values مضافة مرة واحدة. PrintRoutes.all يحتفظ بالقوالب، وFinance route builder محفوظ.
- ترتيب sidebar المالي: currencies ثم exchange-rates ثم categories-reasons؛ ترتيب الكتالوج وbranchIndex الأصلي لم يتغير. اختبار destinations_test لا يتطلب تعديلاً. فحص ساكن: 110 enums مسجلة، 3878 مفتاحاً، +27 FinanceMasterKeys، صفر تكرار مكتشف؛ تعداد القيم من enum declarations والـkey getters (بما فيها مفاتيح الاستثناء المسماة صراحة). لا إضعاف لـkey_registry_test أو ui_quality_gate_test أو crud_screens_use_engine_test.
- A5 مدمجة بالكامل من الفرع (GL picker متعدد الصفحات)، A6/A7 مواصفات فقط ومحجوبتان بـA-76. B-1 غير مدموج ضمن الدفعة. لا تغيير مكون أو اختبارات غير القادمة من الفرعين، ولا migration أو SQL أو قاعدة حية.
- لا تُعد هذه الفحوص الساكنة تشغيل Flutter محلياً. التحقق النهائي: تشغيل push مستقل وتشغيل PR مستقل على رأس الفرع النهائي؛ نتيجة كل تشغيل تُراجع من GitHub Actions. لا تُعدل التقرير مجدداً لمجرد إدراج رقم تشغيل الرأس ذاته حتى لا يتغير SHA بعد التحقق.

<details>
<summary>ملفات #261 المتغيرة عن merge-base (22)</summary>

- `docs/backend/BACKEND_REQUESTS.md`
- `docs/design/specs/V2_FINANCE_BALANCES.md`
- `docs/design/specs/V2_FINANCE_CATEGORIES_REASONS.md`
- `docs/implementation/INTEGRATION_REMAINING.md`
- `docs/archive/reports/V2_INTAKE_A_STATUS.md`
- `docs/implementation/v2_intake_a/finance_balances_coverage.md`
- `docs/implementation/v2_intake_a/finance_balances_integration_impact.md`
- `docs/implementation/v2_intake_a/finance_categories_reasons_coverage.md`
- `docs/implementation/v2_intake_a/finance_categories_reasons_integration_impact.md`
- `lib/app/app_di.dart`
- `lib/app/features/finance/categories_reasons/di/finance_master_di.dart`
- `lib/app/features/finance/categories_reasons/presentation/finance_master.dart`
- `lib/app/features/finance/categories_reasons/presentation/finance_master_keys.dart`
- `lib/app/features/finance/categories_reasons/presentation/routing/finance_master_routes.dart`
- `lib/app/features/finance/presentation/routing/finance_go_routes.dart`
- `lib/app/localization/key_registry.dart`
- `lib/app/routing/route_registry.dart`
- `lib/app/shell/destinations.dart`
- `test/features/finance/categories_reasons/finance_master_cubit_test.dart`
- `test/features/finance/categories_reasons/finance_master_repository_test.dart`
- `test/features/finance/categories_reasons/finance_master_screen_test.dart`
- `test/features/finance/categories_reasons/finance_master_test.dart`

</details>

### قبول المالك المتبقي

- شغّل التطبيق؛ افحص إعدادات الطابعة، صورة صالحة وأخرى مرفوضة، فتح قالب v1 وحفظه كـv2، مقارنة 50×30 و70×50، طباعة تجريبية على SENOR GTP-290B3 عبر COM.
- افتح /settings/printing/templates مع print.templates.manage وبدونها. افتح /finance/categories-reasons بصلاحية وبدونها، JWT للأدوار السبعة وERP16؛ لا تدّعِ ذلك من اختبارات CI.
- المصفوفة البصرية 360/600/900/1200 RTL/LTR وفاتح/داكن. لا إغلاق A6/A7 قبل إغلاق A-76 من Backend.
