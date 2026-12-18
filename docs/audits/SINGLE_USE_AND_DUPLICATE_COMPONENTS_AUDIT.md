# تدقيق المكونات ذات الاستخدام الواحد والتكرار الوظيفي

- **المستودع:** `AhmadKabawa/my_accounting_software`
- **الفرع المرجعي:** `vscode`
- **Commit المرجعي:** `fc8f2d9ba450d849842f5a1b58160ef0b8be990f`
- **تاريخ رأس الفرع:** 2026-12-18
- **نوع الفحص:** تدقيق بنيوي ووثائقي أولي، دون تعديل كود أو تشغيل Flutter/CI.
- **الحالة:** BASELINE COMPLETE / CONSUMER-COUNT AUDIT PENDING

## 1. الملخص التنفيذي

يحتوي المشروع على طبقة Core UI واضحة ومجموعة كبيرة من مكونات الميزات. توجد بالفعل عدة واجهات وأنماط اختيار متجاورة (Picker/Dropdown)، لكن لا يصح اعتبارها نسخاً مكررة لمجرد تشابه الاسم أو الوظيفة الظاهرة؛ بعضها Adapter أو قالب خاص بميزة، وبعضها موثق على أنه Legacy.

أهم نتيجة عملية الآن: **منطقة الاختيار هي المرشح الأول لتدقيق التكرار التفصيلي**. أما المكونات التي تظهر في شاشة واحدة، فلا توجد في هذا الفحص أدلة كافية لتصنيفها كديون أو التوصية بحذفها.

هذا التقرير يفصل بين:
1. حقائق مثبتة من شجرة الفرع والوثائق.
2. مناطق اشتباه تستحق عدّ المستهلكين ومقارنة السلوك.
3. نتائج لم تُحسم بعد، ويجب عدم تحويلها إلى تغييرات كود قبل استكمال الفحص.

## 2. حدود الفحص ومنهجيته

تمت مراجعة شجرة Git للفرع `vscode` عند commit أعلاه، وفحص أسماء ومسارات الملفات، وقراءة الوثائق المعمارية ووثائق الاختيار وترتيب المكونات، مع عينات من نتائج الاختبارات.

لم يتم في هذه المرحلة:
- تحليل AST أو بناء خريطة مراجع دقيقة لكل Widget/Class/Function.
- حساب عدد الاستدعاءات لكل مكوّن في جميع ملفات Dart.
- إثبات أن مكوّناً غير مستخدم عبر البحث عن الاستدعاءات غير المباشرة أو التسجيل الديناميكي.
- تشغيل `dart format` أو `flutter analyze` أو `flutter test`.
- فحص سلوك التطبيق بصرياً أو أثناء التشغيل.

لذلك لا تُقرأ عبارة «استخدام واحد» أو «غير مستخدم» كحقيقة إلا عندما يذكر التقرير دليلاً محدداً. البحث النصي وحده قد يفوّت constructor tear-offs أو exports أو registrations أو استعمالات عامة عبر factories.

## 3. حجم قاعدة الكود عند نقطة الفحص

| المؤشر | العدد |
|---|---:|
| ملفات Dart تحت `lib/` | 1,885 |
| ملفات Dart تحت `test/` | 526 |
| ملفات Dart تحت `lib/app/core/presentation/widgets/` | 138 |
| مجلدات مكونات مباشرة تحت Core Widgets | 57 |
| ملفات Dart في Features | 1,486 |
| ملفات اختبارات معمارية تحت `test/architecture/` | 14 |

هذه أعداد ملفات من شجرة Git، وليست أعداد Widgets أو classes أو استدعاءات. كما أن عدد ملفات الاختبار لا يثبت وحده جودة التغطية.

## 4. النتائج المؤكدة

### 4.1 قواعد المعمارية تمنع التعميم المبكر

تحدد `docs/architecture/ARCHITECTURE_RULES.md` شروط نقل أداة إلى Core:
- أن تكون مستقلة عن Features.
- أن تمثل قدرة مشتركة أو بنية تحتية.
- أن يكون لها مستهلك ثانٍ فعلي أو مبرر معماري واضح.
- أن تملك مسؤولية وواجهة واضحتين وقابلية للاختبار.

وتنص الوثيقة صراحة على عدم إنشاء مكوّن عام لمجرد احتمال إعادة استخدامه مستقبلاً. بناءً عليه، **المكوّن الخاص بميزة واحدة ليس مشكلة تلقائياً**.

### 4.2 أنظمة الاختيار الموجودة

تظهر في الشجرة والوثائق هذه الأنظمة/الطبقات:

| الاسم | الدور بحسب الوثائق | الملاحظة الحالية |
|---|---|---|
| `AppEntityPicker` | منتقٍ عام للكيانات | الأساس المشترك الذي ينبغي أن يمر عبره قالب الاختيار المعتمد |
| `LookupPickerField` | حقل اختيار متعدد لتفاصيل المنتج | قالب Feature فوق المكوّن العام |
| `LookupSinglePickerField` | حقل اختيار مفرد | قالب Feature فوق المكوّن العام |
| `CatalogEntityPickerField` / `CatalogEntityPickerCubit` | تركيب مشترك على مستوى catalog | طبقة وسيطة تفصل واجهة الاختيار عن orchestration المملوك للميزة |
| `AppLookupPicker` | منتقٍ عام أقدم | موصوف في وثائق الاختيار بأنه LEGACY مع إبقائه لمستهلكيه الحاليين |
| `SearchableDropdown` | قائمة منسدلة قابلة للبحث | موصوف بأنه قديم للكتالوجات؛ عدد مستهلكيه الحالي غير محسوم في هذا الفحص |
| `CoreEntityPickerField` | حقل تغليف/واجهة فوق Core picker | لا ينبغي اعتباره منتقياً مستقلاً قبل مقارنة API والسلوك |

**استنتاج:** هذه ليست سبع نسخ مستقلة بالضرورة. توجد طبقات تغليف وتكييف، ولا يمكن تقرير الحذف أو الدمج قبل رسم سلسلة الاستدعاء من المستهلك إلى التنفيذ الفعلي.

### 4.3 وثائق الاختيار لا تعطي حالة موحدة تماماً

تمت مراجعة:
- `docs/audits/ENTITY_PICKER_CONSUMERS_AUDIT.md`
- `docs/audits/CAT02_LEGACY_PICKER_CONSUMER_AUDIT.md`
- `docs/implementation/ENTITY_PICKER_TEMPLATE_REPORT.md`
- `docs/ui/selection-components.md`

وتوضح هذه الوثائق أن ترحيل منتقيات تفاصيل المنتج تحسن، وأن استدعاء `AppEntityPicker` المباشر محكوم بحارس معماري، لكن جرد كل مستهلكي `SearchableDropdown` وواجهات الاختيار الأخرى لم يُعلن مكتملاً. كما تصف بعض الوثائق نفسها بأنها جزئية أو PARTIAL.

توجد حاجة لمراجعة موحدة على commit واحد؛ لا ينبغي دمج أرقام من تقارير مؤرخة أو جزئية وكأنها تمثل الحالة الحالية.

### 4.4 توجد اختبارات مخصصة للحدود والاختيار

من ملفات الاختبار الموجودة في الشجرة:
- `test/architecture/lookup_picker_template_guard_test.dart`
- `test/architecture/legacy_lookup_wrapper_usage_test.dart`
- `test/architecture/catalog_details_boundaries_test.dart`
- `test/core/presentation/widgets/app_entity_picker_test.dart`
- `test/core/presentation/widgets/app_lookup_picker_test.dart`
- `test/core/presentation/widgets/app_searchable_dropdown_test.dart`
- `test/features/catalog/products/details/shared/presentation/lookup_picker_field_test.dart`
- `test/features/catalog/products/details/shared/presentation/lookup_single_picker_field_test.dart`
- `test/features/catalog/shared/presentation/cubit/catalog_entity_picker_cubit_test.dart`

وجود هذه الملفات يثبت وجود اختبارات مكتوبة، لكنه لا يثبت أنها ناجحة على commit المرجع؛ لم تُشغّل في هذا التدقيق.

## 5. تصنيف المكونات ذات الاستخدام الواحد

لا توجد في هذا الفحص قائمة نهائية موثقة بأسماء مكونات Core أو Feature وعدد مستهلكي كل منها. يلزم استخراج هذه القائمة آلياً قبل إصدار أحكام. يعتمد التصنيف المطلوب على القواعد التالية:

| التصنيف | معيار الإثبات | القرار المعتاد |
|---|---|---|
| خاص بميزة واحدة | استخدام واحد، والاسم/الاعتماديات/السلوك خاص بالميزة | إبقاء المكوّن داخل Feature |
| مشترك لكن استخدامه واحد حالياً | API مستقل عن الميزة مع مبرر cross-cutting واضح | إبقاءه مؤقتاً وتوثيق المبرر |
| استخدام واحد وله بديل مشترك مطابق | تطابق السلوك والحالات والصلاحيات وإمكانية الوصول | دراسة ترحيل المستهلك ثم حذف القديم |
| مكرر وظيفياً | مكوّنان أو أكثر يؤديان نفس المسؤولية مع اختلافات قابلة للتوحيد | توحيد تدريجي بعد مقارنة API |
| غير مستخدم | لا مستهلكين بعد فحص imports/exports/registrations/reflection/codegen | مرشح حذف بعد فحص الاختبارات والتوثيق |
| غير محسوم | دليل جزئي أو استعمال غير مباشر محتمل | لا حذف ولا نقل |

### أمثلة على استخدام واحد قد يكون مبرراً

مكوّن مثل محرر مصفوفة متغيرات المنتج أو واجهة مسح باركود قد يكون متخصصاً بطبيعته. حتى لو كان مستهلكه شاشة واحدة، لا يُنقل إلى Core إلا إذا ظهر مبرر معماري أو مستهلك ثانٍ حقيقي.

## 6. قائمة التدقيق التفصيلي المطلوبة

ينبغي أن ينتج المسح التالي جدولاً لكل تعريف Widget/Class/Extension/Helper/Service ذي صلة بواجهة المستخدم:

| الحقل | المطلوب |
|---|---|
| الاسم الكامل | النوع والاسم المؤهل ومسار الملف |
| النوع | Widget / Dialog / Field / Picker / Card / Helper / Service |
| عدد المستهلكين | عدد مواضع الاستدعاء الفعلية، لا عدد نتائج البحث الخام فقط |
| المستهلكون | مسارات الملفات وأسماء الميزات |
| الاختبارات | ملفات الاختبار ذات الصلة |
| الاعتماديات | هل يعتمد على Feature محددة أو Core فقط؟ |
| البدائل | أسماء المكونات ذات المسؤولية المتقاربة |
| الحالة | Shared / Feature-specific / Single-use / Duplicate / Unused / Unknown |
| التوصية | Keep / Consolidate / Migrate / Deprecate / Delete candidate |
| المخاطر | اختلاف سلوك أو صلاحيات أو ترجمة أو RTL أو responsive |

ويجب أن يغطي المسح على الأقل:
- Widgets وStatefulWidgets وStatelessWidgets.
- Dialogs وBottomSheets وFields وPickers.
- Cards وSections وFilterBars وToolbars.
- Extensions وHelpers وFormatters وValidators.
- Services وCoordinators وBuilders الخاصة بالعرض.
- exports وbarrel files وDI registrations وroutes وfactories.
- الاختبارات وملفات golden/snapshot إن وجدت.

## 7. أولويات التدقيق

### P0 — إكمال خريطة أنظمة الاختيار

1. استخراج جميع تعريفات واستدعاءات `AppEntityPicker` و`AppLookupPicker` و`SearchableDropdown` و`CoreEntityPickerField`.
2. رسم سلسلة التغليف: المستهلك ← Feature adapter ← Core widget.
3. مقارنة حالات single/multi، البحث، التصفية، الفرز، quick-create، loading/error/empty، RTL، responsive، والصلاحيات.
4. تحديد المستهلكين الذين يمكن نقلهم إلى القالب المعتمد.
5. التحقق من أن اختبارات الحارس تمنع عودة الاستخدامات القديمة.

### P1 — مكونات Core ذات الاستعمال المنفرد

إحصاء مستهلكي المكونات الـ57 وتصنيفها. لا يُقترح حذف مكوّن لمجرد أن عدد مستهلكيه واحد؛ يجب مراجعة مسؤوليته وسبب وجوده.

### P1 — تكرار مكونات Features

مقارنة المكونات المتشابهة بين ميزات catalog وfinance وغيرها، خصوصاً:
- Filter bars
- Stats bars/cards
- Form fields
- Empty/loading states
- Confirmation/edit dialogs
- Detail sections
- Data table/card/grid wrappers

لا يكفي تشابه الشكل؛ يجب مقارنة السلوك والاعتماديات وعقود البيانات.

### P2 — الكود غير المستخدم

فحص العناصر التي لا تملك مراجع:
- ملفات ومكونات قديمة.
- wrappers وaliases.
- helpers وextensions.
- enums/configs.
- registrations وDI bindings.

يجب استبعاد generated code، وواجهات التصدير العامة، ومواضع التسجيل الديناميكي من أحكام «غير مستخدم» السطحية.

### P2 — فجوات الاختبارات

ربط كل مكوّن مشترك باختبار مباشر أو اختبار تكاملي يثبت سلوكه. لا تُنشأ اختبارات شكلية لمجرد زيادة العدد؛ تُختبر الحالات الحرجة والعقود التي قد تنكسر عند التوحيد.

## 8. توصيات أولية

1. اعتماد `LookupPickerField` و`LookupSinglePickerField` كواجهة الاستهلاك المعتادة في تفاصيل المنتج وفق وثيقة `docs/ui/selection-components.md`، مع احترام حدود Core/Feature.
2. عدم حذف `AppLookupPicker` أو `SearchableDropdown` قبل جرد المستهلكين الفعليين وإتمام الترحيل والاختبارات.
3. عدم نقل المكونات المتخصصة إلى Core لمجرد أنها Widgets أو لأنها ذات مستهلك واحد.
4. عدم تنفيذ تنظيف شامل أو إعادة تسمية جماعية قبل تسليم خريطة الاعتماديات.
5. فصل كل مرحلة ترحيل في PR مستقل صغير، مع اختبارات تثبت التكافؤ السلوكي.

## 9. بوابة قبول التدقيق النهائي

لا يُعلن التدقيق النهائي مكتملاً حتى تتحقق الشروط التالية:

- [ ] لكل مكوّن مرشح جرد عدد المستهلكين ومساراتهم.
- [ ] فُحصت الاستدعاءات غير المباشرة والتسجيلات وexports.
- [ ] فُصلت مكونات Feature-specific عن المكونات العامة.
- [ ] وُثقت حالات التكرار مع مقارنة سلوكية، لا تشابه أسماء فقط.
- [ ] لكل مرشح حذف دليل عدم الاستخدام وخطة تحقق من عدم كسر التطبيق.
- [ ] رُبطت المكونات المهمة باختبار أو وُثقت فجوة الاختبار.
- [ ] شُغّلت الاختبارات ذات الصلة وسُجلت النتائج مع SHA.
- [ ] لم يُعدّل أي كود إنتاجي ضمن مرحلة التدقيق.

## 10. المصادر داخل المستودع

- `docs/architecture/ARCHITECTURE_RULES.md`
- `docs/architecture/CORE_USAGE.md`
- `docs/audits/ENTITY_PICKER_CONSUMERS_AUDIT.md`
- `docs/audits/CAT02_LEGACY_PICKER_CONSUMER_AUDIT.md`
- `docs/implementation/ENTITY_PICKER_TEMPLATE_REPORT.md`
- `docs/ui/selection-components.md`
- `docs/product/COMPONENT_WORK_ORDER.md`
- `test/architecture/lookup_picker_template_guard_test.dart`
- `test/architecture/legacy_lookup_wrapper_usage_test.dart`

---

**الخلاصة:** هذا التقرير يثبت خط أساس موثقاً ويحدد مناطق التكرار المحتملة وقواعد اتخاذ القرار. لكنه لا يدّعي بعد أنه أحصى كل مكوّن وكل استدعاء. الخطوة التقنية التالية هي بناء خريطة المستهلكين الدقيقة على نفس SHA، ثم تحديث هذا الملف بالأعداد والقرارات المدعومة بالأدلة قبل أي تنظيف للكود.


## 11. المرحلة الثانية — تدقيق المكونات القديمة ومقارنة المسؤوليات

- **فرع الكود المفحوص:** `vscode`
- **Commit الكود:** `fc8f2d9ba450d849842f5a1b58160ef0b8be990f`
- **Commit التقرير السابق:** `4c70f2e4f0361a306bb9d988b3cfd0b52794af7e`
- **نطاق هذه المرحلة:** المكونات القديمة في مسار Picker/Dropdown، والواجهات الحديثة المقابلة لها.
- **الحالة:** مراجعة مصدر وتعريفات واستخدامات موثقة؛ تعداد كل الاستدعاءات في المستودع ما زال غير مكتمل، ولم تُشغّل الاختبارات.

### 11.1 المكونات القديمة التي ثبت وجودها واستخدامها

| المكوّن القديم | مكان التعريف | أماكن الاستخدام التي أمكن إثباتها | الحالة |
|---|---|---|---|
| `SearchableDropdown<T>` | `lib/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart` | `catalog/attributes/presentation/widgets/attribute_editor_lookup_fields.dart` (اختيار وحدة الخاصية ومجموعة خيارات الخاصية)، `catalog/product_types/presentation/dialogs/product_type_size_system_picker.dart` (اختيار SizeSystem)، إضافة إلى `category_selection_picker.dart` و`lookup_filter_bar.dart` القديمين | ما زال مستخدماً في كود إنتاجي؛ لا يمكن حذفه الآن |
| `AppLookupPicker<T>` | `lib/app/core/presentation/widgets/app_lookup_picker/app_lookup_picker.dart` | يُستدعى من `LookupMultiPicker` و`LookupSinglePicker` القديمين في Feature catalog؛ لم يثبت في هذه المرحلة مستهلك إنتاجي مباشر آخر | الـCore widget قديم، والـwrappers معلّمة Deprecated؛ يلزم إثبات المستهلكين قبل الحذف |
| `LookupMultiPicker` | `catalog/products/details/pickers/presentation/widgets/lookup_multi_picker.dart` | wrapper قديم يستدعي `AppLookupPicker<CatalogLookup>` بوضع متعدد | `@Deprecated('Use LookupPickerField.')` |
| `LookupSinglePicker` | `catalog/products/details/pickers/presentation/widgets/lookup_single_picker.dart` | wrapper قديم يستدعي `AppLookupPicker<CatalogLookup>` بوضع مفرد | `@Deprecated('Use LookupPickerField or LookupSinglePickerField.')` |
| `CategorySelectionPicker` | `catalog/products/details/pickers/presentation/widgets/category_selection_picker.dart` | يستخدم `AppChipSelect` للتحديد المتعدد و`SearchableDropdown<CatalogLookup>` لاختيار التصنيف الأساسي | `@Deprecated('Use the catalog category tree picker flow.')` |
| `LookupFilterBar` | `catalog/products/details/pickers/presentation/widgets/lookup_filter_bar.dart` | يستخدم `AppChipSelect<bool>` لمرشح الحالة و`SearchableDropdown<CatalogLookup>` لمرشح التصنيف الأب | `@Deprecated('Use LookupPickerField filters from LookupFieldSpec.')` |

**مهم:** ملفا `LookupMultiPicker` و`LookupSinglePicker` يعرّفان wrappers قديمة ويستدعيان `AppLookupPicker` داخلياً. وجودهما لا يثبت وحده أن شاشات الإنتاج ما زالت تستدعيهما. كما أن تصديرهما من `pickers/presentation/pickers.dart` يبقيهما جزءاً من واجهة التوافق حتى لو لم يظهر استدعاء مباشر. لا أصنفهما «غير مستخدمين» قبل استكمال بحث المراجع في كل ملفات المستودع.

### 11.2 أين ما زال SearchableDropdown مستخدماً ولماذا؟

1. **محرر خصائص المنتج**
   - `lib/app/features/catalog/attributes/presentation/widgets/attribute_editor_lookup_fields.dart`
   - `AttributeUnitPicker`: اختيار وحدة قياس الخاصية من `AttributeUnitChoice`.
   - `AttributeOptionSetPicker`: اختيار مجموعة خيارات الخاصية من `AttributeOptionSetChoice`.
   - كلاهما يمرر خيارات محمّلة من `AttributeLookupsState`، ويستخدم `SearchableDropdownMode.panel`، مع إبقاء العنصر المختار غير النشط ضمن الخيارات عند الحاجة.
   - هذه بيانات domain خاصة بميزة attributes، وليست تلقائياً نفس `CatalogLookup` أو نفس endpoint الخاص بكتالوجات تفاصيل المنتج.

2. **اختيار نظام المقاسات**
   - `lib/app/features/catalog/product_types/presentation/dialogs/product_type_size_system_picker.dart`
   - يستخدم `SearchableDropdown<SizeSystem>` بعد جلب أنظمة المقاسات عبر `GetSizeSystemsUseCase`.
   - `SizeSystem` كيان domain مستقل؛ لا يجوز استبداله آلياً بـ`CatalogLookupKind.sizes` أو `sizeGroups`، فهذه مفاهيم مختلفة.

3. **واجهات قديمة في تفاصيل المنتج**
   - `category_selection_picker.dart`: اختيار تصنيفات متعددة مع تعيين تصنيف أساسي.
   - `lookup_filter_bar.dart`: اختيار تصنيف أب كمرشح داخل شريط فلاتر.
   - كلا الملفين معلّمان Deprecated، لكن لكل منهما سلوك مركّب لا يساوي حقل اختيار مفرد عادي.

4. **استخدامات أخرى موثقة في مراجعة سابقة**
   - مراجعة `ENTITY_PICKER_CONSUMERS_AUDIT.md` على commit أقدم سجلت استخداماً في محرر خصائص السمات ونظام المقاسات وواجهات التصنيفات والفلاتر. هذه المراجعة السابقة جزئية وعلى commit مختلف؛ لذلك استُخدمت كدليل مساند فقط، لا كإحصاء نهائي على commit هذه المرحلة.

### 11.3 مقارنة: هل تنفذ المكونات المهمة نفسها؟

| المقارنة | المهمة المشتركة | الفروق الجوهرية | الحكم |
|---|---|---|---|
| `AppLookupPicker` مقابل `AppEntityPicker` | اختيار كيان/عنصر من قائمة مع بحث وحالة تحميل | القديم يقبل كائنات عامة مباشرة ويملك وضع single/multiple؛ الاختيار المتعدد فيه staged حتى Done. الحديث يعتمد `AppEntityOption` وعقد selection/query أوضح، ويدعم filters/sorts والتحميل الإضافي وquick-add بصيغة مهيكلة | تداخل وظيفي كبير، لكن ليس تطابقاً كاملاً. الحديث هو الاتجاه المستهدف؛ الترحيل يحتاج adapter واختبارات تكافؤ |
| `SearchableDropdown` مقابل `AppEntityPicker` | اختيار عنصر واحد قابل للبحث | SearchableDropdown مخصص أساساً لاختيار مفرد، والمالك يدير تحميل البيانات والبحث؛ يدعم autocomplete أو panel. AppEntityPicker أوسع ويغطي المفرد والمتعدد والفلاتر والترتيب والصفحات والإضافة السريعة | بديل محتمل في حالات lookup البسيطة، وليس استبدالاً آلياً لكل استعمال |
| `LookupMultiPicker` مقابل `LookupPickerField` | اختيار متعدد من كتالوج | الأول wrapper قديم على AppLookupPicker؛ الثاني يعمل مع LookupFieldSpec وLookupPickerCubit وCatalogEntityPickerField، مع قواعد الفلترة والترتيب والتحميل وQuick Create | نفس المجال العام، والقالب الجديد هو المسار الموصى به |
| `LookupSinglePicker` مقابل `LookupSinglePickerField` | اختيار عنصر واحد من lookup | القديم يمرر CatalogLookup مباشرة إلى AppLookupPicker؛ الجديد adapter فوق LookupPickerField، ويحل العنصر المختار من cache مع fallback للاسم/المعرّف | تقارب وظيفي قوي؛ الجديد يحافظ على عقد lookup الموحد |
| `CategorySelectionPicker` مقابل `LookupPickerField` | كلاهما يتيح اختيار تصنيف | القديم يجمع اختيار عدة تصنيفات وتحديد primary category؛ القالب الجديد يختار عناصر حسب spec، بينما تدفق شجرة التصنيفات يدير الهرمية والعلاقات | لا تستبدله بحقل lookup عادي؛ استخدم تدفق category tree |
| `LookupFilterBar` مقابل فلاتر `LookupFieldSpec` | تصفية lookup حسب خصائص مثل التصنيف والحالة | القديم شريط فلاتر مستقل بواجهة chips وdropdown؛ الجديد يصف قدرات الفلاتر داخل spec ويعرضها في سياق picker | نفس غرض التصفية جزئياً، لكن واجهة الاستخدام والسياق مختلفان؛ يحتاج نقل سلوك لا مجرد استبدال widget |
| `CoreEntityPickerField` مقابل `CatalogEntityPickerField` | كلاهما يمرر البيانات إلى AppEntityPicker | الأول façade عامة في Core ولا تعتمد على Feature؛ الثاني composition point مملوك لطبقة catalog ويضيف خيار select-all ويستعمل Cubit خاصاً بخيارات catalog المحدودة | نفس محرك العرض تقريباً، لكن حدود الملكية والاستخدام مختلفة؛ لا تدمجهما دون قرار معماري |
| `AppEntityPickerAdapter` مقابل `CoreEntityPickerField` | كلاهما يكيّف props إلى AppEntityPicker | Adapter يطبع callback البحث إلى query بسيط ويغلف عقداً أقدم/أبسط؛ CoreEntityPickerField يقدم واجهة أوسع تشمل quick-add وpagination وfilters/sorts | تداخل واضح في التغليف؛ يستحقان مراجعة API، لكن ليسا متطابقين تماماً |

### 11.4 مكونات حديثة تؤدي دوراً متشابهاً لكنها ليست نسخاً مستقلة

- `LookupPickerField` ينسق حالة lookup وspec ثم يبني `CatalogEntityPickerField<int>`؛ لا يستدعي AppEntityPicker مباشرة في النسخة التي فُحصت.
- `LookupSinglePickerField` adapter يثبت وضع الاختيار المفرد فوق `LookupPickerField`.
- `LocalLookupPickerField` adapter يكيّف قائمة محلية تملكها Feature إلى نفس عقد LookupPickerCubit وLookupPickerField.
- `CatalogEntityPickerField` هو composition point في catalog ويبني AppEntityPicker.
- `CoreEntityPickerField` façade مستقلة في Core تبني AppEntityPicker، وتستخدمها على الأقل حقول العملات/الدول في:
  - `lib/app/features/finance/currencies/presentation/widgets/currency_country_picker_field.dart`
  - `lib/app/features/finance/shared/presentation/currency_picker_field.dart`
- `AppEntityPickerAdapter` مستخدم في `lib/app/features/pricing/shared/presentation/pricing_filter_pickers.dart` لتكييف فلتر قائمة الأسعار.

هذا يعني أن تعدد أسماء الطبقات لا يساوي بالضرورة تكرار محرك الاختيار؛ عدة طبقات adapters تحافظ على ملكية البيانات والصلاحيات ومصادر البحث في Feature بينما تعيد استخدام AppEntityPicker.

### 11.5 ملاحظات حول AppDropdownMenu وAppChipSelect

- `AppChipSelect` في الاستعمالين القديمين أعلاه ليس بديلاً عن entity picker: الأول multi-select لتصنيفات، والثاني filter ثنائي للحالة. تشابه «اختيار قيمة» لا يعني وحدة المسؤولية.
- `AppDropdownMenu` قائمة أوامر/خيارات مرتبطة بإجراء أو قائمة قصيرة، وليست تلقائياً منتقي كيان مع بحث وبيانات وتحميل. لذلك لا أعدّه بديلاً لـSearchableDropdown أو AppEntityPicker.
- لم يكتمل جرد مستهلكي AppDropdownMenu وAppChipSelect على مستوى المستودع في هذه المرحلة.

### 11.6 قائمة قرار عملية للمكونات القديمة

| العنصر | القرار المقترح الآن | سبب القرار |
|---|---|---|
| `LookupMultiPicker` | ترحيل/إزالة لاحقاً بعد إثبات المستهلكين | Deprecated ويكرر مهمة قالب LookupPickerField |
| `LookupSinglePicker` | ترحيل/إزالة لاحقاً بعد إثبات المستهلكين | Deprecated وله adapter حديث واضح |
| `AppLookupPicker` | إبقاء مؤقتاً حتى يصبح عدد المستهلكين صفراً | ما زال مستخدماً داخل wrappers القديمة، وقد توجد مراجع غير مباشرة |
| `SearchableDropdown` | إبقاء؛ لا تحذف | مستخدم في محرر attributes ونظام المقاسات، إضافة إلى ملفات legacy |
| `CategorySelectionPicker` | استبدال بتدفق category tree بعد فحص مستهلكيه | مسؤولية مركبة وهرمية |
| `LookupFilterBar` | ترحيل سلوك الفلاتر إلى LookupFieldSpec حيث ينطبق | Deprecated، لكنه ليس مجرد picker حقل |
| `CoreEntityPickerField` | إبقاء كواجهة عامة مستقلة | يستخدم خارج catalog في finance |
| `CatalogEntityPickerField` | إبقاء كحدّ تركيب مملوك لـcatalog | يربط Core picker بعقد catalog دون نقل ملكية البيانات إلى Core |
| `AppEntityPickerAdapter` | مراجعة توحيد API مع CoreEntityPickerField | تداخل تغليف واضح؛ يلزم فحص جميع المستهلكين قبل الدمج |

### 11.7 ما لم يُثبت بعد

- العدد الإجمالي الدقيق لمواضع إنشاء `SearchableDropdown` في كامل المستودع على commit المرجع.
- العدد الإجمالي لمستهلكي `AppLookupPicker` وwrappers الأربعة القديمة.
- هل كل الملفات المصدّرة من `pickers.dart` ما زالت مستوردة في مواضع إنتاجية.
- مستهلكو `AppDropdownMenu` و`AppChipSelect` في بقية الميزات.
- نجاح اختبارات المكونات أو حراس المعمارية؛ تمت قراءة ملفات الاختبار فقط ولم يتم تشغيل Flutter.
- التطابق البصري وسلوك RTL وkeyboard/focus وإمكانية الوصول على runtime.

**تنبيه منهجي:** GitHub Code Search أعاد صفراً للأسماء الدقيقة رغم أن تعريفاتها مثبتة في ملفات موجودة على commit المرجع؛ لذلك لم أستخدم نتيجة البحث هذه كدليل غياب. الأعداد في هذا القسم هي مواضع مثبتة من ملفات مقروءة أو من تدقيق سابق جزئي، وليست ادعاءً بإحصاء شامل.

### 11.8 الخطوة التالية لإغلاق هذا التدقيق

1. استخراج جميع الاستدعاءات والمراجع لكل رمز قديم عبر ملفات `lib/` و`test/` و`docs/` وملفات exports/DI، مع تجاهل التعليقات عند احتساب الاستخدامات.
2. فصل مواضع التعريف والاختبار والتصدير عن مواضع الاستخدام الإنتاجي.
3. بناء مصفوفة تكافؤ سلوكي لكل زوج مرشح، تتضمن single/multi، local/remote search، pagination، selected item خارج النتائج، inactive values، quick-create، permissions، error/loading/empty، RTL، keyboard/focus.
4. بعد ذلك فقط، إعداد خطة ترحيل صغيرة لكل مكوّن قديم، دون حذف أي ملف قبل إثبات صفر مستهلكين وتشغيل الاختبارات.

**خلاصة المرحلة الثانية:** أقدم المكونات التي ما زالت لها استعمالات إنتاجية مؤكدة هي `SearchableDropdown` في محرر خصائص المنتج ونظام المقاسات. أما `AppLookupPicker` فيظهر داخل wrappers قديمة معلّمة Deprecated؛ لم يثبت بعد أن هذه wrappers لها مستهلكون إنتاجيون مباشرين. المكونات الحديثة تتشارك محرك AppEntityPicker لكنها ليست كلها نسخاً متطابقة: بعضها يملك بيانات lookup، وبعضها adapter، وبعضها façade عامة. لذلك التوحيد الصحيح يكون على مستوى المحرك والعقود مع الحفاظ على تدفقات domain المتخصصة، لا باستبدال كل Dropdown بمنتقي واحد.
