# خريطة تغطية التدقيق على الفرع: الشاشات والملفات التابعة وما لم يُفحص

- **المستودع:** `AhmadKabawa/my_accounting_software`
- **الفرع:** `docs/audit-pricing-parties-2026-12-27`
- **مرجع المقارنة:** `main` عند `56f4de0e3380e323e059684b2817c32b7b24a958`
- **تاريخ إعداد الخريطة:** 2026-12-28
- **المنهج:** قراءة GitHub ومقارنة refs وقراءة ملفات التدقيق الموجودة على الفرع. لا تشغيل للتطبيق أو الاختبارات، ولا تعديل لكود المنتج.

## 1. النتيجة التنفيذية للمقارنة

مقارنة `main...docs/audit-pricing-parties-2026-12-27` أظهرت:

- الفرع متقدم بـ **5 commits** عن مرجع `main`، ولا توجد commits متأخرة عنه وقت المقارنة.
- الملفات المختلفة عن `main` خمسة، وجميعها ملفات Markdown جديدة تحت `docs/audits/`.
- **لم يظهر أي ملف Dart أو SQL أو اختبار أو إعداد CI جديد في فرق الفرع عن main.**
- بالتالي لا يصح وصف هذه الملفات بأنها «شاشات أُضيفت إلى التطبيق». الذي أُضيف هو توثيق تدقيق لخمس وحدات/موضوعات.

| الملف المضاف مقارنة بـ main | نطاق التوثيق |
|---|---|
| `CATALOG_UI_CORE_AUDIT_2026-12-27.md` | Catalog والمنتجات والقوالب والـpickers وحدود Core |
| `PRICING_PARTIES_UI_CORE_AUDIT_2026-12-27.md` | التسعير والأطراف ومحرراتها |
| `FINANCE_UI_CORE_ARCHITECTURE_AUDIT_2026-12-28.md` | المالية ومساراتها والملفات المرتبطة |
| `PURCHASING_ORG_UI_CORE_AUDIT_2026-12-28.md` | المشتريات والتنظيم، مع مراجعة حدودية للمخزون |
| `WEEKLY_UI_CORE_SKILLS_AUDIT_2026-12-28.md` | ملاحظات الأسبوع على الواجهة والـCore والمهارات والتوثيق |

هذه المقارنة تثبت اختلاف الملفات بالنسبة إلى ref المقارن فقط؛ لا تثبت أن هذه المجالات أو الشاشات أُنشئت حديثاً في التطبيق.

## 2. معنى «الشاشة» وحدود الوحدة التي يجب تدقيقها

في هذا التقرير، كلمة **الشاشة** تعني **الوحدة الوظيفية الكاملة التي يصل إليها المستخدم وينفذ من خلالها مهمة**، لا ملف `*_screen.dart` أو `*_page.dart` منفرداً.

ويشمل نطاق الشاشة، بقدر ارتباطه الفعلي بها:

1. **الدخول والتنقل:** route، route registry، guards، deep links، breadcrumbs، سياق الفرع/الكيان، الوصول من القوائم واللوحات.
2. **الواجهة المركبة:** الصفحة، header، tabs، sections، panels، sidebars، tables، cards، tree، empty/loading/error states، responsive behavior وRTL.
3. **كل المحررات التابعة:** create/edit dialogs، صفحات التحرير، inline editors، محررات الأقسام والحقول، quick-add، confirmation dialogs، preview، واختيار الكيانات.
4. **دورة حياة العمل:** validation، dirty state، save/submit، cancel/close، unsaved-changes guard، retry، refresh، conflict handling، optimistic updates.
5. **الحالة والمنطق:** Cubit/BLoC/Controller، state/effect، coordinators، view-mode restore، filters، sorting، pagination، selection، orchestration.
6. **البيانات والعقود:** Domain models/use cases، repositories، data sources، mappers، API/REST/RPC، query parameters، permissions/RLS، migrations ذات الصلة.
7. **المكونات المشتركة:** Core templates/widgets، design tokens، shared pickers، shared formatters، dialogs، navigation shell، وسجل الاستثناءات.
8. **التحقق والتوثيق:** unit/widget/architecture/integration tests، screen registry، screen exceptions، feature recipes، backend contracts، والـbrief/decision records.

**قاعدة الربط:** إذا كان الملف يخدم الشاشة أو محررها أو تدفقها أو عقد بياناتها، فهو ضمن خريطة تبعيات الشاشة حتى لو كان في مجلد آخر. لكن لا يعني ذلك أن كل ملف مشترك يصبح ملكاً حصرياً لشاشة واحدة؛ المكوّن المشترك يُراجع مرة على مستوى Core ثم تُراجع طريقة استهلاكه في كل شاشة.

### مستويات الجرد

| المستوى | ماذا يعني | ما الذي يمكن ادعاؤه |
|---|---|---|
| L0 — ملف | قراءة ملف أو قائمة ملفات محددة | هذا الملف قُرئ فقط |
| L1 — مكوّن/تدفق | قراءة محرر أو picker أو section مع بعض مستهلكيه | هذا التدفق/المكوّن مغطى جزئياً |
| L2 — شاشة وظيفية | ربط route والصفحة والمحررات والحالة والبيانات والاختبارات ذات الصلة | الشاشة مغطاة ضمن الملفات والعلاقات التي تم تتبعها |
| L3 — ميزة | جرد جميع الشاشات والتدفقات والـsubfeatures التابعة للميزة | يمكن وصف الميزة بأنها مجرودة على مستوى الشاشات |
| L4 — التطبيق | جرد كل الميزات وكل علاقات الاستهلاك المشتركة | لا يُدّعى إلا بعد جرد آلي/يدوي شامل قابل لإعادة الإنتاج |

**مستوى التقارير الموجودة ليس موحداً:** بعضها L2 لعينة شاشات، وبعضها L1 لمكوّن picker، وبعضها L0/توثيق تنفيذ، وبعضها جرد ملفات أو routes. لا يوجد في الوثائق الحالية ما يثبت اكتمال L4 لكل التطبيق.

## 3. خريطة الشاشات والميزات التي وثقتها التقارير

القوائم أدناه هي **الشاشات/المسارات التي ظهرت في نطاق التقارير**، وليست ادعاءً بأن كل شاشة في الميزة قد فُحصت من جميع الطبقات.

### 3.1 Catalog

المصدر: `CATALOG_UI_CORE_AUDIT_2026-12-27.md` مع وثائق CAT-02 ذات الصلة.

**المساحات والشاشات التي شملتها الخريطة:**

- Catalog Hub.
- قوائم الكيانات المرجعية: Products، Product Types، Attributes، Option Sets، Categories، Brands، Tags، Colors، Size Systems، Size Groups، Sizes، Units، Collections، Materials، Fabric Types، Seasons، Countries، Age Groups، Sports، Care Instructions، Genders.
- Products list.
- Product Types list وProduct Type Details.
- Product Details / Product Workspace.
- Product Wizard وخطواته W1/W2.
- Product Quick Setup.
- Product Task Screen.
- أقسام تفاصيل المنتج التي ذُكرت: Basic، Categories، Attributes، Option Sets، Variants، Colors، Sizes، Barcodes، Images، Units، Pricing/Market Costs، والطباعة.
- Product Line وrollups وVariant Scope وlookup pickers.
- جداول العلاقات المضمنة في تفاصيل المنتج/نوع المنتج.

**المحررات والتدفقات التابعة التي يجب احتسابها ضمن الشاشة:**

- محررات السمات ومجموعات الخيارات.
- محررات الألوان والتسعير وتكلفة السوق.
- حقول اختيار العملة والجنس والكيانات.
- Wizard steps وQuick Add وunsaved-change guard.
- محررات/أقسام variants والباركود والصور والمقاسات.
- حفظ Product Workspace، dirty tracking، conflict handling، preview rail، والمهام.

**مستوى التغطية:** جرد ميزة واسع على مستوى المجالات والأنماط، مع قراءة عميقة لعينة من الملفات والعقود والاختبارات. ليس تدقيقاً سطراً بسطر لكل ملفات Catalog، ولا اختباراً حياً لكل محرر.

**أشياء لم تُحسم/لم تُفحص بالكامل:** كل مستهلك legacy picker على مستوى المستودع؛ كل حالات كل محرر؛ كل مسارات REST/RPC/RLS/Storage؛ السلوك المرئي الفعلي على الأجهزة؛ وكل أقسام Catalog غير المذكورة في العينة.

### 3.2 Pricing & Parties

المصدر: `PRICING_PARTIES_UI_CORE_AUDIT_2026-12-27.md`، مع `PRICE_FIX_1_IMPLEMENTATION.md` وبعض سجلات التنفيذ.

**Pricing:**

- Pricing Overview.
- Price Lists list/editor/loader.
- Price Rules list/editor/loader.
- Price Alerts.
- Product Pricing داخل Product Details.
- Product Price Form وMarket Cost Form.
- Price Card dialog، اختيار المنتجات/التصنيفات/الوسوم/الماركات/أنواع المنتجات، أهداف ربط القاعدة، وجداول/ملخصات أثر السعر.

**Parties:**

- Parties Overview.
- Customer/Supplier list.
- Party Detail.
- Party children/roles.
- Party Role Editor.
- Address Editor.
- Party lookup fields.
- بيانات الهوية والأدوار والعناوين والرموز والبريد.

**مستوى التغطية:** L2 لعينة واسعة من صفحات/محررات Pricing وParties كما في جدول التقرير، مع ملاحظات مصدرية. ليس إثباتاً بأن جميع الحالات التشغيلية أو جميع استدعاءات Backend قد اختُبرت.

**غير محسوم:** التشغيل الحي لعمليات lookup/RPC، مصدر توليد customer_code/supplier_code، قرار البريد والعناوين، إعادة إنتاج كل مشاكل تفاصيل الأطراف، وسلوك الصلاحيات الفعلي.

