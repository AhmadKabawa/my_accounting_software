# تقرير استكمال تكامل Shell Sidebar + Countries + Colors + Catalog Sort UX

**التاريخ:** 2026-11-30  
**فرع العمل:** `integration/shell-sidebar-countries-colors-catalog-sort-ux`  
**الحالة:** إصلاحات Flutter مكتملة ضمن النطاق؛ Push وPR CI ناجحان على SHA 56944cd122df7c993df104f95fc6a59c8906cec6 (1854 اختباراً ناجحاً). التحقق البصري وطلبات Backend ما زالت خارج التنفيذ.

## 1. التحقق من Git والدمج

تم التحقق من الفروع فعلياً، لا من أسمائها أو أرقام Commit قديمة:

| الفرع | HEAD الذي تم التحقق منه |
|---|---|
| `vscode` | `056e07b54348eae65504c266fe64d6af39fd1477` |
| `fix/shell-sidebar-countries-colors` | `8224afa9fededf5e97ff5a1cf35665f3be7ea83e` |
| `fix/catalog-core-sort-ux` | `3401778e8a625822a641523f10a4ec8ad030631d` |
| Integration عند بدء المراجعة | `b5d53544b7894489eb6c9328e790b1e9efcb9cb5` |

إثباتات التاريخ:

- PR #39 دمج `fix/shell-sidebar-countries-colors` إلى Integration، وMerge Commit هو `355c87592af57dacb6dc25a04380468718377be0`.
- PR #41 دمج فرع حل تعارضات Catalog Sort UX إلى Integration، وMerge Commit هو `4c660f54d44479564f96abde27036bb2239f0f5d`.
- مقارنة `fix/shell-sidebar-countries-colors...integration` أعادت `behind_by = 0`؛ كل تاريخ فرع Shell موجود في Integration.
- مقارنة `fix/catalog-core-sort-ux...integration` أعادت `behind_by = 0`؛ كل تاريخ فرع Catalog Sort موجود في Integration.
- ملفات P1 الأساسية متطابقة Blob-for-Blob بين فرع P1 وIntegration:
  - `sort_panel.dart`
  - `crud_list_config.dart` (واجهة `CrudSortConfig`)
  - `sort_criteria.dart`
- لم يتم دفع Commit إلى `vscode` ولم يتم دمج Integration إليه. PR #42 مفتوح بوضع Draft لأغراض CI والمراجعة فقط، ولا يُدمج ضمن هذه المهمة.

## 2. الإصلاحات المنفذة

### Sidebar

- إصلاح حالة جذر القسم في `AppSidebar`: صف «نظرة عامة» يصبح المحدد عند مطابقة مسار القسم، بينما يبقى صف القسم الرئيسي مفتاح Accordion فقط.
- لا يتغير سلوك القسم الذي لا يحتوي أبناء، ولا سلوك الشريط المطوي.
- إضافة اختبار Regression يفحص Semantics للصف المحدد وللقسم المفتوح.
- تمت مراجعة منطق prefix matching، فتح القسم النشط، Accordion، مجموعات الهاتف، وحالة المجموعات في `AppDoubleSidebar`.
- اختبارات Sidebar الحالية تغطي مجموعات الهاتف والتابلت، الفتح/الطي المستقل، وحالة المجموعة النشطة.

### Countries

- تم التحقق من ظهور Countries تحت `groupClassification` بعد الفئات العمرية.
- يستخدم Sidebar وCatalog Hub المفتاح `CountriesKeys.title` والمسار `/catalog/countries`.
- `CountriesRoutes` ضمن `CatalogRoutes.all` واختبار route parity يحرس ظهور جميع مسارات Catalog أو وجود Allowlist صريحة.
- `AppIcons.countries` موجود.
- `countriesListConfig.manageAccess` يستخدم `Permissions.masterData.manage` للكتابة؛ القراءة تتبع صلاحيات/RLS الكتالوج كما في النموذج الحالي. لم يتم تخفيف أو استبدال آلية الصلاحيات.

### Colors

- إصلاح `matchesHexQuery` لقبول الاستعلام المختصر مثل `f00` ومطابقته مع HEX الكامل المكافئ، مع دعم البادئة وحالة الأحرف ورفض الاستعلام غير الصالح.
- إضافة `relativeLuminance` وفق WCAG sRGB كأداة Domain نقية.
- إضافة اختبارات لقيم Relative Luminance، HEX المختصر، حدود Hue على جانبي النطاقات، الألوان المحايدة، والبني.
- إضافة `ColorSortField.hue`، ومفتاح Localization «درجة اللون»، وإظهار خيار Hue فقط عندما تكون `ColorsCapabilities.serverHue` مفعلة.
- تبقى `ColorsCapabilities.serverHue = false` لأن قائمة الألوان Server Pagination وBackend لا يوفّر أعمدة Hue/Family/Luminance بعد.
- عند تفعيل القدرة مستقبلاً، يوسّع query builder معيار Hue في موضعه إلى `color_family_order` ثم `hue` ثم `relative_luminance DESC`، مع `id ASC` للاستقرار؛ ويُحافظ على أولوية بقية معايير P1 واتجاهاتها.
- لا توجد فلترة أو فرز محلي على الصفحة الحالية.

### Catalog Sort UX / P1

- الحفاظ على `SortPanel` و`CrudSortConfig` و`SortCriteria` كما هي في P1؛ لم تُنشأ نسخة مستقلة للألوان.
- إضافة مسار Hue في إعدادات الألوان خلف قدرة Backend، مع اختبار يثبت ترتيب معيار Hue داخل الأولويات المتعددة.
- أصلحت أربعة ملفات CRUD كانت تستخدم `SortCriteria` و`SortCriterion` و`SortDirection` دون استيراد الأنواع المشتركة:
  - Categories
  - Size Groups
  - Sizes
  - Size Systems
- فصلت بناء بطاقة Size System إلى `size_system_card.dart` لتصبح `size_systems_list_config.dart` بطول 235 سطراً، ضمن حد 250 سطراً الذي يحرسه اختبار العمارة.

### Responsive Form Header

- أصلحت حساب عرض رأس `AppFormDialog` على الهاتف باستخدام عرض viewport ناقص هوامش Design Tokens، بدلاً من الاعتماد على قيود LayoutBuilder غير المضمونة وحدها.
- يظل العنوان والأزرار في صف واحد عندما تكفي المساحة، وتنتقل الأزرار أسفل العنوان عندما لا تكفي.

## 3. Supabase — فحص قراءة فقط

تم فحص المخطط الحي والقيود والفهارس والمشغلات باستعلامات قراءة فقط. لم تُنفذ أي Migration أو كتابة بيانات.

- `public.colors.code`: ‏`varchar(50) NOT NULL` وله قيد تفرد `colors_code_key`.
- `public.colors.hex_code`: ‏`varchar(9)` قابل لـ NULL؛ وقيد التنسيق يقبل `#RRGGBB` أو `#RRGGBBAA`.
- لا يوجد قيد/فهرس تفرد على HEX المعياري.
- لا توجد أعمدة `hue` أو `saturation` أو `lightness` أو `color_family` أو `relative_luminance`.
- المشغل غير الداخلي الوحيد على `colors` هو `trg_set_updated_at`؛ لا يوجد Trigger لتوليد رمز اللون.
- الفحص التجميعي الحالي وجد 3 سجلات ألوان و3 قيم HEX معيارية متميزة دون تكرار في هذه العينة فقط. هذا لا يحمي من إدخالين متزامنين مستقبلاً.

### قرار رمز اللون

الحقل `code` الحالي لا يصلح لإعادة استخدامه كرمز HEX ثابت:

- `ColorNameAutofill` يولده حالياً من بادئة الاسم ومجموع قنوات RGB.
- `ColorIdentitySection` يعرضه كحقل قابل للتعديل.
- `_draftJson` يرسله من العميل عند الإنشاء والتعديل.
- قيد التفرد الحالي على `code` فقط، ولا يوجد توليد موثوق في قاعدة البيانات.

لذلك لم أجعل الحقل للقراءة فقط ولم أغيّر تنسيق الرمز أو السجلات القديمة. طلب Backend المفصل موجود في `docs/backend/COLORS_GENERATED_CODE_REQUEST.md`.

## 4. الوثائق وطلبات Backend

- تم تحديث `docs/architecture/DESIGN_SYSTEM.md` بسلوك Sidebar وحالة Overview وعقد Colors Hue.
- تم تحديث `docs/OPEN_DECISIONS.md` بمعرفات جديدة:
  - `D-INT-SB-01`, `D-INT-SB-02`
  - `D-INT-COLOR-01`, `D-INT-COLOR-02`, `D-INT-COLOR-03`
  - `D-INT-SORT-01`
  - `D-INT-DOC-01`
- تم توسيع `docs/backend/COLORS_HUE_FAMILY_REQUEST.md` ليشمل التطبيع، دوال SQL، الأعمدة المولدة، ترتيب العائلة وRelative Luminance، الفهارس، تعدد الفرز، NULLS LAST، شكل الطلب والاستجابة واختبارات القبول.
- تم تحديث `docs/backend/COLORS_GENERATED_CODE_REQUEST.md` بنتائج فحص المخطط الحي وسبب عدم صلاحية الحقل الحالي كرمز HEX ثابت.
- المسار المطلوب في التعليمات `docs/architecture/DATA_MODEL.md` غير موجود؛ الوثيقة الفعلية هي `docs/backend/DATA_MODEL.md` وقد تمت قراءتها. لم أنشئ نسخة مكررة.
- تمت مراجعة `CAT-07_colors.md` و`CAT-07_descriptive_tables.md`، إضافة إلى تقرير تدقيق Sidebar/Catalog وتقرير Shell السابق.

## 5. CI والاختبارات

لم يتم تشغيل Flutter محلياً؛ كل النتائج أدناه من GitHub Actions على Flutter 3.38.1.

### خط الأساس قبل إصلاحات Hardening

- Run 46337925744: Analyze والتنسيق ناجحان، والاختبارات فاشلة.
- نتيجة الاختبارات: 1847 ناجحاً واختباران فاشلان.
- سببا الفشل: تجاوز product_type_size_groups_section.dart حد 250 سطراً، واعتماد اختبار AppTabs على نصوص ترجمة غير موجودة في شجرة الاختبار.
- لم يكن خط الأساس أخضر؛ لا يوجد رقم تشغيل أخضر سابق يمكن تسجيله قبل التعديلات.

### إصلاحات ما قبل التحقق النهائي

- Run 46339579770 وRun 46339585833 على SHA 682def144bda0883bae530fd1f9aebdcb1f6f129 فشلا في Analyze بسبب معاملات fake Brands الاختيارية غير nullable بلا قيم افتراضية.
- عولج ذلك في commit 2aab8654a405aaa062f6f9b4d896707d115f6fa9 بإضافة defaults المطابقة للتنفيذ الفعلي: PaginatedParserPresets.supabase وpage = 1 وlimit = 20.
- بعد تنسيق CI، اختُصر ملف product_type_size_groups_section.dart باستخدام متغير section مشترك؛ حجمه النهائي 248 سطراً، ضمن حد 250.
- أُبقيت الاختبارات كاملة ولم تُعطّل أي assertions أو قواعد معمارية.

### التحقق النهائي على كود الفرع

- SHA الكود الذي اجتاز التحقق: 56944cd122df7c993df104f95fc6a59c8906cec6.
- Push Run [46340551595](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/46340551595): **نجاح** التنسيق والتحليل وجميع الاختبارات؛ 1854 tests passed.
- PR Run [46340558523](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/46340558523): **نجاح** فحص التنسيق والتحليل وجميع الاختبارات؛ 1854 tests passed.
- فحوص Sidebar Overview Regression وWCAG Light/Dark واختبار العمارة لحد الأسطر اجتازت ضمن الاختبارات النهائية.
- تم تحديث هذا التقرير بعد نجاح التشغيلين لتسجيل النتائج؛ تحديث التقرير توثيقي فقط ولا يغيّر كود SHA الذي اختُبر.

## 6. جدول حالة التسليم

| المجال | المنفذ | التحقق الحالي | الحالة |
|---|---|---|---|
| Git merge | التحقق من ancestry وMerge Commits للفرعين | GitHub compare + PR #39/#41 | مُتحقَّق بـ CI / GitHub |
| P1 SortPanel | الحفاظ على ملفات P1 دون استبدال | تطابق Blob SHA ومراجعة الكود | بقراءة الكود |
| Sidebar Overview | إصلاح active state وRegression للـ Semantics | Run 46340551595 و46340558523 | مُتحقَّق بـ CI |
| Sidebar groups / RTL / motion | مجموعات الهاتف وAppDoubleSidebar وSemantics | الاختبارات النهائية نجحت؛ العرض الفعلي غير مفحوص | مُتحقَّق بـ CI؛ الفحص البصري يحتاج متصفح |
| Sidebar Light/Dark | توكنز وحدود WCAG وفحوص التباين | اختبارات Light/Dark نجحت في التشغيلين | مُتحقَّق بـ CI |
| Sidebar D-INT-SB-03 | لا خطوط شجرية ولا شرائط مؤشر؛ تعبئة واحدة وحد outlineVariant | OPEN_DECISIONS وDESIGN_SYSTEM واختبارات Sidebar | بقراءة الكود + مُتحقَّق بـ CI |
| Countries | Sidebar + Hub + route parity + permission config | مراجعة الكود واختبارات المشروع | مُتحقَّق بـ CI |
| Colors HEX/HSL | shorthand search وHSL وRelative Luminance | اختبارات الوحدة النهائية | مُتحقَّق بـ CI |
| Colors Hue | composite multi-sort خلف قدرة Backend | serverHue=false؛ Backend لا يوفّر الأعمدة | جزئي؛ التعطيل مقصود |
| Color Code | فحص الحقل والمخطط وطلب Backend | Supabase read-only + مراجعة الكود | غير مُتحقَّق (يحتاج Supabase/Backend) |
| CRUD P1 imports | إصلاح أربعة imports | Analyze النهائي ناجح | مُتحقَّق بـ CI |
| Size Systems line limit | استخراج البطاقة | ملف القائمة 235 سطراً واختبار العمارة ناجح | مُتحقَّق بـ CI |
| Product Type Size Groups line limit | استخراج تأكيد الحذف واختصار حالة القسم | 248 سطراً واختبار العمارة ناجح | مُتحقَّق بـ CI |
| AppTabs regression | selectors ثابتة بدل نص الترجمة | اختبار AppTabs ضمن التشغيل النهائي | مُتحقَّق بـ CI |
| Brands LIKE escaping | helper مشترك واختبارات مدخل المستخدم | Analyze واختبارات نهائية ناجحة | مُتحقَّق بـ CI |
| AppFormDialog mobile | إصلاح حساب العرض واختبار Regression | اختبار Regression ضمن التشغيل النهائي | مُتحقَّق بـ CI |
| Supabase | فحص schema فقط | فحص قراءة فقط؛ لا Migration أو كتابة | بقراءة الكود/فحص سابق؛ لا تغييرات قاعدة |
| Documentation | التقارير والقرارات وطلبات Backend والفهرس | مراجعة الملفات وتحديث النتائج النهائية | بقراءة الكود |
| Visual QA | Chrome 360/600/900/1200 وRTL/LTR وLight/Dark | لم ينفذ في هذه البيئة | غير مُتحقَّق (يحتاج متصفح) |

## 7. ما لم ينفذ والمخاطر

1. **Backend Hue:** يلزم نشر الأعمدة والدوال والفهارس وعقد تعدد الفرز قبل تفعيل `ColorsCapabilities.serverHue`.
2. **Generated Color Code:** يلزم اعتماد Backend لتوليد الرمز من HEX مع قيد تفرد canonical HEX ومعالجة التزامن والبيانات القديمة. لم تُجرَ أي تغييرات قاعدة بيانات.
3. **Unique HEX:** عدم وجود قيد تفرد حالي يعني أن عدم وجود تكرار في السجلات الثلاثة لا يضمن سلامة الإدخالات المستقبلية.
4. **CI:** تحقق النجاح النهائي على Push Run 46340551595 وPR Run 46340558523 (1854 اختباراً ناجحاً في كل منهما). المتبقي هو الفحص البصري اليدوي على Chrome والتحقق من طلبات Backend.
5. **PR:** PR #42 يبقى Draft للمراجعة وتشغيل CI فقط؛ لا تدمجه إلى `vscode` ضمن هذه المهمة.

**لم يتم دفع أي تغيير مباشرة إلى `vscode`، ولم يتم دمج فرع Integration إليه.**
