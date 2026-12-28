# تدقيق UI/Core وClean Architecture — Catalog

- **تاريخ الفحص والتوثيق:** 2026-12-27
- **المستودع:** `AhmadKabawa/my_accounting_software`
- **الفرع المرجعي وقت الفحص:** `docs/audit-pricing-parties-2026-12-27`
- **Commit المرجعي:** `f5e7b369758289a22fa6f8be5315146f117c2f53`
- **Commit الأساس الذي أشار إليه تقرير Pricing & Parties:** `56f4de0e3380e323e059684b2817c32b7b24a958`
- **نوع العمل:** Static Source Review وتوثيق فقط. لم تُعدّل ملفات التطبيق أو قواعد البيانات أو عقود Backend، ولم تُشغّل Flutter أو الاختبارات أو CI.

> يميز التقرير بين ما تؤكده الملفات والاختبارات والـ registries، وبين الاستنتاجات التصميمية وما يحتاج اختباراً تشغيلياً. وجود اختبار معماري يثبت وجود حارس/عقد في المصدر، لكنه لا يعني أن الاختبار شُغّل في هذا التدقيق.

## 1. نطاق الفحص

### داخل النطاق

1. **Catalog Hub:** صفحة الوحدة، مجموعات التنقل، البحث وبطاقات المناطق.
2. **الكيانات المرجعية:** المنتجات، أنواع المنتجات، التصنيفات، الماركات، الوسوم، الألوان، المقاسات وأنظمة المقاسات، الوحدات، المواسم، الخامات والمواد، البلدان، الفئات العمرية، الرياضات، تعليمات العناية، مجموعات الخيارات والسمات والمجموعات.
3. **Product workspace:** قائمة المنتجات، إنشاء المنتج ومعالج الإعداد السريع، صفحة تفاصيل المنتج، المراحل/التبويبات، المتغيرات، السمات، الألوان، المقاسات، الباركود، الصور، وحدات البيع، التسعير والطباعة.
4. **Shared Catalog:** Product Line وrollups، Variant Scope، lookup pickers، سياق المنتج، المهام ولوحات العمل.
5. **Core & Architecture:** CRUD engine، Entity Picker، قوالب الصفحات والمحررات، سجل الشاشات والاستثناءات، اختبارات حدود الميزات والمعمارية.
6. **Tests inventory:** جرد ملفات اختبارات Catalog واختبارات Architecture ذات الصلة من شجرة المستودع.

### خارج النطاق

- لم تتم مراجعة كل سطر في جميع ملفات Catalog البالغ عددها الكبير مراجعة يدوية؛ الفحص التفصيلي ركز على الشاشات والقوالب والعقود المعمارية والملفات المشار إليها في الاختبارات والاستثناءات.
- لم يتم تشغيل التطبيق أو التحقق البصري الحي على Desktop/Mobile أو RTL/LTR.
- لم يتم استدعاء Supabase/RPC أو فحص RLS أو migrations المنشورة أو بيانات فعلية.
- لم يتم تشغيل الاختبارات، format، analyze، build أو CI.
- لم يتم إجراء تعديل على كود التطبيق أو Core أو Backend.

## 2. بنية Catalog وحجمها

يحتوي `lib/app/features/catalog/` على المجالات التالية بحسب شجرة الملفات عند Commit المرجعي:

| المجال | عدد الملفات التقريبي في الشجرة |
|---|---:|
| Products | 774 |
| Size Systems | 152 |
| Product Types | 88 |
| Brands | 75 |
| Colors | 73 |
| Sports | 67 |
| Categories | 66 |
| Option Sets | 66 |
| Tags | 65 |
| Attributes | 64 |
| Units | 57 |
| Collections | 52 |
| Materials | 48 |
| Fabric Types | 48 |
| Age Groups | 47 |
| Care Instructions | 47 |
| Seasons | 48 |
| Countries | 34 |
| Shared | 64 |
| **اختبارات Catalog** | **305 ملف اختبار** |

الأعداد جرد ملفات من الشجرة وليست قياساً لعدد الشاشات أو جودة التنفيذ.

## 3. خريطة الشاشات والقوالب

المصدر المرجعي للتصنيف هو `docs/ui/screen_registry.md`.

| الشاشة / المساحة | القالب أو النمط المسجل | الحكم |
|---|---|---|
| Catalog Hub | `AppModuleOverviewTemplate` | مطابق للتصنيف |
| قوائم الكيانات المرجعية | `CrudListScreen + CrudListConfig + CrudDataSection` | النمط القياسي المسجل |
| Products list | `CrudListScreen` مع table/cards/grid وquery filters | مطابق للنمط |
| Product Types list | CRUD engine | مطابق للنمط |
| Product Type Details | `AppPageBody + AppPageHeader + AppTabs` وحالات خاصة | استثناء مسجل: missing-operational-template |
| Product Details | Product Workspace منسق عبر Runtime وPageBuilder وStages | استثناء مبرر وظيفياً، مع دين قالب تشغيلي مسجل |
| Product Wizard | Wizard workflow | نمط مخصص مناسب لإنشاء تدريجي |
| Product Quick Setup | `FormPageTemplate` ضمن خطوة الإعداد الأخيرة | نمط مسجل |
| Product Task Screen | لوحات مهام خاصة | استثناء مسجل لنمط التفاصيل |
| جداول العلاقات داخل Product Type/Product Details | Embedded / parent-scoped | ليست شاشات CRUD مستقلة |

القوائم المرجعية التي يسجلها Screen Registry كقوائم CRUD قياسية تشمل: Age Groups، Attributes، Brands، Care Instructions، Categories، Collections، Colors، Countries، Fabric Types، Genders، Materials، Option Sets، Product Types، Products، Seasons، Size Groups، Sizes، Size Systems، Sports، Tags، Units.

**ملاحظة:** وصف الشاشة بأنها «مطابقة للتصنيف» يعني أن نمطها المسجل متوافق مع نوع الشاشة. لا يعني أن كل قدراتها أو كل سلوك Backend قد تم اختباره عملياً في هذا التدقيق.

## 4. النتائج والملاحظات المؤكدة من المصدر

### CAT-01 — Product Details لا يستخدم DetailPageTemplate

- **الملف:** `lib/app/features/catalog/products/details/shell/presentation/pages/product_details_page.dart`
- **التركيب:** الصفحة تفوض بناء المساحة إلى `ProductDetailsPageBuilder` وتستخدم `ProductDetailsRuntime` و`ProductDetailsStatusSync` و`ProductDetailsDirtyTracker` و`ProductDetailsUnsavedChangesHandler`.
- **الدليل التشغيلي في الكود:** إدارة مسودات متعددة، dirty tracking، حارس مغادرة الصفحة، حفظ منسق، معالجة تعارضات، تحديث الملخص، ومراحل المنتج.
- **الواجهة:** `ProductDetailsPageContent` تعرض مراحل ثابتة على Desktop، إعدادات/تبويبات، محتوى مخصصاً، شريط حفظ ثابتاً ومعاينة جانبية.
- **الحكم:** الاستثناء مفهوم؛ هذه مساحة عمل للمنتج وليست صفحة تفاصيل بسيطة لكيان ذي حقول ثابتة. لكن Screen Exceptions يسجل `missing-operational-template` إلى أن يستطيع DetailPageTemplate دعم anchors وpreview workflows.
- **التوصية:** لا تُجبر الصفحة على DetailPageTemplate بصورته الحالية. ادرس استخراج قدرات Core المطلوبة (anchors، pinned navigation، preview rail، save lifecycle) إلى واجهات عامة ثم قيّم نقل ما يمكن نقله دون كسر تجربة Workspace.
- **الأولوية:** متوسطة؛ قرار تصميم Core قبل أي إعادة كتابة للصفحة.

### CAT-02 — Product Type Details خارج قالب التفاصيل التشغيلي

- **الملف:** `lib/app/features/catalog/product_types/presentation/pages/product_type_details_screen.dart`
- **الدليل:** يستخدم `AppPageBody` و`AppPageHeader`، وحالات Loading/Failure/Loaded، و`AppTabs` لأقسام Size Groups وAttributes وOption Sets وCare Instructions.
- **الحكم:** استثناء مسجل في `docs/ui/screen_exceptions.md` بسبب `missing-operational-template`.
- **التوصية:** تقييم ملاءمة `DetailPageTemplate` مع دعم أقسام العلاقات والتبويبات وأفعال التحرير. إذا كانت قدرات القالب لا تغطي احتياج الصفحة، وسّع Core أولاً بدلاً من بناء قالب محلي آخر. لا تنقل الصفحة لمجرد توحيد شكلي.
- **الأولوية:** متوسطة.

### CAT-03 — دين دورة حياة محررات المنتج المخصصة

- **الملفات المسجلة في `test/architecture/crud_exceptions.dart`:**
  - `products/details/colors/presentation/sections/product_color_editor_dialog.dart`
  - `products/details/pricing/presentation/dialogs/product_market_cost_form.dart`
  - `products/details/pricing/presentation/dialogs/product_price_form.dart`
  - `products/details/pricing/presentation/dialogs/product_pricing_cost_dialog.dart`
- **الدليل:** هذه الملفات مدرجة كـ temporary debt مع خطة مراجعة/ترحيل إلى دورة حياة المحرر المشترك.
- **الحكم:** دين مسجل، وليس استنتاجاً من اسم الملف فقط.
- **التوصية:** مراجعة كل محرر مقابل `EntityEditor` / `EntityEditorConfig` وواجهات Core الحالية. احتفظ بالحقول والسياسات الخاصة بالمنتج داخل Feature، وانقل دورة الحياة العامة (dirty/save/error/validation/close) إلى Core عند ملاءمتها. لا تدمج الحوارات المركبة أو المعاينات للقراءة فقط قسراً في محرر CRUD.
- **الأولوية:** متوسطة-عالية.

### CAT-04 — استخدامات Entity Dropdown القديمة لاختيار كيانات مرجعية

- **الملفات المسجلة ضمن `deprecatedExceptions`:**
  - `products/details/pricing/presentation/dialogs/product_market_cost_form.dart` — اختيار العملة.
  - `products/details/pricing/presentation/dialogs/product_price_form.dart` — اختيار العملة.
  - `size_systems/groups/presentation/widgets/size_group_editor_fields.dart` — اختيار الجنس.
- **المعيار:** `CoreEntityPickerField` من خلال حد المنتقي المشترك.
- **الحكم:** دين توافق/ترحيل مؤكد في سجل الاستثناءات.
- **التوصية:** ترحيل هذه الحقول إلى `CoreEntityPickerField` مع الحفاظ على query/permission/loading/error/empty semantics، وعدم الاكتفاء بتبديل الواجهة إذا كان مصدر البيانات أو عقد الاختيار مختلفاً.
- **الأولوية:** متوسطة.

### CAT-05 — خيارات hide-delete القديمة في Attributes وCategories

- **الملفات:** 
  - `attributes/presentation/attributes_list_config.dart`
  - `categories/presentation/categories_list_config.dart`
- **الدليل:** مدرجة في `deprecatedExceptions` تحت detector: `hide_delete`.
- **الحكم:** استخدام خيار قديم يحتاج التحول إلى عقد `canDelete` وسبب مترجم/واضح للمستخدم.
- **التوصية:** تحديد سياسة الحذف لكل كيان بوضوح (صلاحية، ارتباطات، أو منع حذف) ثم تمرير capability والسبب إلى CRUD engine. لا تُظهر إجراء حذف معطلاً بلا تفسير، ولا تستبدل المنع بإخفاء غير موثق.
- **الأولوية:** متوسطة.

### CAT-06 — حدود ملكية Product Details محمية باختبارات Architecture

- **الاختبار:** `test/architecture/catalog_details_boundaries_test.dart`.
- **ما يفرضه:** يمنع استيراد تنفيذات sibling detail owners، ويقصر التواصل بين أقسام تفاصيل المنتج على العقود المشتركة المسموحة. كما يحدد استثناءات ضيقة لمدخلات picker وWizard وبعض shared contracts.
- **الحكم:** اتجاه معماري جيد ومقصود، ويجب الحفاظ على allow-list الدقيقة وعدم توسيعها لتسهيل الاستيراد بين الأقسام.
- **التوصية:** أي مشاركة جديدة بين Pricing/Colors/Variants/Barcodes/Attributes داخل تفاصيل المنتج تمر عبر `details/shared` أو عقد Core محايد، لا عبر استيراد تنفيذ قسم شقيق.
- **الأولوية:** مستمر — حارس معماري.

