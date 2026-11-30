# تقرير استكمال تكامل Shell Sidebar + Countries + Colors + Catalog Sort UX

**التاريخ:** 2026-11-30  
**فرع العمل:** `integration/shell-sidebar-countries-colors-catalog-sort-ux`  
**الحالة:** استكمال الإصلاحات الممكنة في Flutter؛ تغييرات Backend ونتيجة آخر تشغيل كامل للاختبارات ما زالت معلقة.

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

لم يتم تشغيل Flutter محلياً؛ التحقق يتم حصراً عبر GitHub Actions على Flutter 3.38.1. لا يُعد وجود اختبار Regression دليلاً على نجاحه حتى يكتمل CI.

### خط الأساس قبل إصلاحات Hardening

- Run \`46337925744\`: Analyze والتنسيق ناجحان، والاختبارات فاشلة.
- نتيجة الاختبارات: 1847 ناجحاً واختباران فاشلان.
- سببا الفشل اللذان ظهرا في السجل:
  1. تجاوز \`product_type_size_groups_section.dart\` حد 250 سطراً.
  2. اختبار \`AppTabs\` اعتمد على نصوص ترجمة غير موجودة في شجرة الاختبار.
- لم يكن خط الأساس أخضر؛ لا يوجد رقم تشغيل أخضر سابق يمكن تسجيله قبل التعديلات.

### تشغيل ما قبل إصلاح fake Brands

- Push Run \`46339579770\` وPR Run \`46339585833\` على SHA \`682def144bda0883bae530fd1f9aebdcb1f6f129\` فشلا في Analyze، لذلك تم تخطي الاختبارات.
- سبب الفشل: معاملات \`parser\` و\`page\` و\`limit\` في \`_BrandsApiClient.getPaginated\` كانت اختيارية وغير nullable بلا قيم افتراضية.
- أصلح ذلك في commit \`2aab8654a405aaa062f6f9b4d896707d115f6fa9\` بإضافة القيم الافتراضية المطابقة للتنفيذ الفعلي: \`PaginatedParserPresets.supabase\` و\`1\` و\`20\`، مع إبقاء المعاملات اختيارية.
- راجعت كذلك اختبار تهريب LIKE وتأكدت من توقع عدد الشرطات العكسية الناتج عن طبقتي escaping.

### التحقق النهائي

- أحدث HEAD وقت تحرير هذا القسم: \`6b9806a78b603bc4abe6f89f61491144259ff3f0\` (تحديث التقرير والفهرس بعد إصلاح الكود).
- نتيجة CI على هذا الـ HEAD لم تُسجل بعد؛ لا يُعلن نجاح Analyze أو Tests قبل اكتمال Push Run وPR Run على هذا التغيير.
- بعد التشغيل النهائي يجب إدراج رقمي Push وPR ونتيجة كل خطوة هنا. عند ظهور فشل، تُقرأ سجلات الوظيفة ويُصلح السبب قبل اعتماد النتيجة.

## 6. جدول حالة التسليم

| المجال | المنفذ | التحقق الحالي | الحالة |
|---|---|---|---|
| Git merge | التحقق من ancestry وMerge Commits للفرعين | GitHub compare + PR #39/#41 | متحقق |
| P1 SortPanel | الحفاظ على ملفات P1 دون استبدال | تطابق Blob SHA ومراجعة الكود | متحقق بقراءة الكود |
| Sidebar Overview | إصلاح active state وإضافة Regression للـ Semantics | الاختبار موجود؛ CI النهائي لم يكتمل | بقراءة الكود؛ يحتاج CI |
| Sidebar groups / RTL / motion | مراجعة مجموعات الهاتف وAppDoubleSidebar وSemantics | مراجعة الكود؛ التفاعل البصري غير منفذ | بقراءة الكود؛ التحقق البصري يحتاج متصفح |
| Sidebar Light/Dark | توكنز وحدود WCAG وفحوص التباين | الاختبارات موجودة؛ CI النهائي لم يكتمل | بقراءة الكود؛ يحتاج CI ومتصفح |
| Sidebar D-INT-SB-03 | إزالة خطوط الشجرة وشرائط المؤشر وحصر التعبئة | القرار مسجل في OPEN_DECISIONS وDESIGN_SYSTEM | متحقق بقراءة الكود |
| Countries | Sidebar + Hub + route parity + permission config | مراجعة الكود والاختبارات الموجودة | متحقق بقراءة الكود؛ CI يحتاج إكمال |
| Colors HEX/HSL | shorthand search وHSL وRelative Luminance | مراجعة الكود واختبارات الوحدة | متحقق بقراءة الكود؛ CI يحتاج إكمال |
| Colors Hue | composite multi-sort gated by backend capability | \`serverHue=false\`؛ Backend لا يوفّر الأعمدة | جزئي؛ التعطيل مقصود |
| Color Code | فحص الحقل والمخطط وكتابة طلب Backend | Supabase read-only + مراجعة الكود | Backend مطلوب |
| CRUD P1 imports | إصلاح أربعة imports | Analyze سابق على HEAD أقدم نجح | متحقق بقراءة الكود؛ CI النهائي مطلوب |
| Size Systems line limit | استخراج البطاقة | ملف القائمة 235 سطراً؛ اختبار العمارة مطلوب | متحقق بقراءة الكود؛ CI النهائي مطلوب |
| Product Type Size Groups line limit | استخراج تأكيد الحذف إلى helper مشترك | ملف القسم عند 250 سطراً | متحقق بقراءة الكود؛ CI النهائي مطلوب |
| AppTabs regression | selectors ثابتة بدل نص الترجمة | إصلاح موجود؛ CI النهائي مطلوب | متحقق بقراءة الكود؛ CI النهائي مطلوب |
| Brands LIKE escaping | helper مشترك واختبارات لمدخل المستخدم | تحليل الكود وتوقعات الاختبار | متحقق بقراءة الكود؛ CI النهائي مطلوب |
| AppFormDialog mobile | إصلاح حساب العرض واختبار Regression | اختبار موجود؛ CI سابق لم يثبت نجاحه على أحدث HEAD | يحتاج CI النهائي |
| Supabase | فحص schema فقط | استعلامات قراءة فقط؛ لا Migration أو كتابة | متحقق بقراءة الكود/فحص سابق |
| Documentation | تحديث التقارير والقرارات وطلبات Backend وفهرس README | الملفات موجودة ومفهرسة | متحقق بقراءة الكود |
| Visual QA | Chrome 360/600/900/1200 وRTL/LTR وLight/Dark | لم ينفذ في هذه البيئة | غير مُتحقّق (يحتاج متصفح) |

## 7. ما لم ينفذ والمخاطر

1. **Backend Hue:** يلزم نشر الأعمدة والدوال والفهارس وعقد تعدد الفرز قبل تفعيل `ColorsCapabilities.serverHue`.
2. **Generated Color Code:** يلزم اعتماد Backend لتوليد الرمز من HEX مع قيد تفرد canonical HEX ومعالجة التزامن والبيانات القديمة. لم تُجرَ أي تغييرات قاعدة بيانات.
3. **Unique HEX:** عدم وجود قيد تفرد حالي يعني أن عدم وجود تكرار في السجلات الثلاثة لا يضمن سلامة الإدخالات المستقبلية.
4. **CI:** لا يعتبر نجاح الاختبارات مؤكداً حتى يكتمل Run #46330331544 أو Run #46330334154؛ يجب إدخال النتيجة النهائية هنا.
5. **PR:** PR #42 يبقى Draft للمراجعة وتشغيل CI فقط؛ لا تدمجه إلى `vscode` ضمن هذه المهمة.

**لم يتم دفع أي تغيير مباشرة إلى `vscode`، ولم يتم دمج فرع Integration إليه.**
