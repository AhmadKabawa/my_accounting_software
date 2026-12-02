# Step 0 — دراسة QuickCreate على مستوى المشروع (تسليم أولي معتمد للنمط)

**التاريخ:** 2026-12-02  
**الفرع:** vscode  
**قرار المالك:** 0أ — نمط مختلط حسب الحقل  
**الحالة:** عقد النمط ومعايير القبول محسومة؛ جرد التغطية النهائي لكل Features وتدقيق كل مستهلك ما زال تسليم فريق قبل التعميم.

## 1. القرار المعماري

يمدد QuickCreate الموجود في Core ولا يعاد بناؤه. يحدد النمط حسب طبيعة الكيان:
1. Direct quick-create: مرجع بسيط منخفض التعقيد مع صلاحية catalog.manage.
2. Specialized editor: كيان ذو علاقات/قواعد/تركيب يحتاج محرره المالك.
3. Derived/computed: قيمة تنتج من بيانات أخرى ولا تُنشأ كسجل مرجعي.
4. Owner Route: الانتقال إلى شاشة الميزة المالكة عبر route فقط وفق ADR-0004، ثم الرجوع وتحديث lookup.

لا Feature يستورد Presentation/Repository/Cubit/Data من Feature أخرى.

## 2. ما أثبته فحص فرع vscode

- يوجد العقد: `lib/app/core/foundation/quick_create/quick_create_launcher.dart`. الواجهة `QuickCreateLauncher.launch(QuickCreateKind)` تعيد ID، والأنواع الحالية: brand/category/color/country/gender/productType.
- يوجد منتقٍ مفرد: `SearchableDropdown`؛ يدعم البحث المحلي أو callback خادمي `onQueryChanged`، وحالات التحميل/الخطأ/لا نتائج و`onAddNew`.
- يوجد `AppChipSelect` للاختيارات القصيرة والمتعددة؛ البحث المحلي اختياري وليس مفعلاً افتراضياً.
- يوجد `SortPanel` لترتيب قوائم الكتالوج متعدد المعايير؛ ليس بديلاً عن فلاتر سياقية داخل منتقي lookup.
- توجد اختبارات Core للعقد والمنتقيات. وجود المكونات لا يثبت أن جميع منتقيات CAT-02 تستخدمها أو تفعّل البحث/الفلترة/الترتيب.
- توجد شاشات/فلاتر قائمة في ميزات الكتالوج (brands/categories/colors/genders/units/product_types/size_systems/sports/tags/attributes وغيرها). هذا فهرس أولي من مسارات الفرع، وليس تدقيقاً نهائياً لكل موضع استدعاء.

## 3. مصفوفة النمط المبدئية للكتالوج وCAT-02

| الكيان/الحقل | النمط | سبب الاختيار/الحد |
|---|---|---|
| brands, countries, genders, product_types | Direct عبر launcher أو Route حسب محرر المالك الحالي | مراجع بسيطة؛ لا CRUD مكرر |
| colors البسيطة | Direct/محرر اللون المعتمد | لا تخلط اللون البسيط بتركيبة اللون |
| categories | Owner Route / شجرة متخصصة | علاقات أب/ابن وتصنيف أساسي؛ لا حوار مسطح |
| product color composition/components | Specialized editor | أجزاء ونسب ومجموع 100% لكل جزء |
| size groups/sizes | Owner Route إلى CAT-07 | مجموعات مركزية وعلاقات نوع/جنس؛ لا إنشاء مجموعة خاصة بالمنتج |
| attributes / product_type_attributes | Owner Route / محرر Master Data | تعريفات typed وrequired مرتبطة بنوع المنتج |
| product_attribute_values | Specialized typed editor | القيمة تتبع تعريف الخاصية ولا تنشأ كمرجع حر |
| units | Direct/lookup | اختيار مرجعي مفرد في توليد المتغيرات |
| SKU | Derived/computed مع تعديل مسموح | اقتراح من أجزاء المنتج، ليس كياناً مرجعياً |
| barcode | Specialized input/generation | factory/internal ويدوي دائماً؛ ليس QuickCreate مرجعياً |
| part_name | نص حر مع اقتراحات اختيارية | تسمية نصية لا FK |
| percentages / counts / slug suggestions | Derived/validated | قيم محسوبة/مقيدة وليست كيانات مرجعية |

هذه مصفوفة أولية قابلة للتفصيل بعد تتبع كل موضع استعمال فعلياً؛ لا تنشئ CRUD أو تفتح أزرار إضافة قبل التحقق من مالك الكيان.

## 4. عقد تجربة البحث والاختيار والإضافة والعودة

- بحث بالاسم المحلي، الاسم البديل/الترجمة، والكود عند توفره.
- فلاتر سياقية حقيقية فقط (نشط، أب/فرع، نوع، جنس، مجموعة مقاسات، عائلة لون عند دعم Backend).
- ترتيب افتراضي ثابت: sort_order ثم الاسم، أو الاسم المحلي؛ مع كاسر تعادل ID.
- القوائم الكبيرة: بحث/فلترة/ترتيب server-side مع pagination؛ لا معالجة محلية لصفحة جزئية.
- القوائم الصغيرة المحدودة: يمكن استخدام بحث/فرز محليين.
- متعدد/مفرد حسب العلاقة؛ البحث أو الفلترة لا يمسحان المختارات؛ تعرض المختارات مع إزالة فردية.
- عند الإضافة: يغلق المحرر/Route، تحفظ حالة المستدعي وdirty values، يعاد تحميل lookup، ثم يحدد العنصر الجديد للمفرد أو يضاف للمتعدد.
- الصلاحية الحالية catalog.manage؛ RLS/server validation هو حد الأمان، وإخفاء الزر UX فقط.
- يمنع تكرار CRUD؛ نفس Repository/UseCase/route المالك ينفذ الإنشاء.

## 5. معايير القبول

1. كل حقل مرجعي في CAT-02 له مالك بيانات ومرجع lookup واضح.
2. كل منتقي طويل/غير محدود يحقق البحث والفلاتر السياقية والترتيب؛ المختصر يبرر عدم إظهار البحث.
3. server pagination لا يخلطها فرز/فلترة محلية.
4. العودة من dialog/route لا تفقد dirty fields أو المختارات أو موضع القسم.
5. بعد الإنشاء يظهر العنصر الجديد دون إعادة تحميل الصفحة كاملة.
6. لا يظهر QuickCreate بلا catalog.manage، والخادم يرفض الكتابة غير المصرح بها.
7. لا Feature-to-Feature imports؛ ADR-0004 مطبق.
8. اختبارات widget/repository/route لكل نوع، RTL/LTR، لوحة مفاتيح، وحالات empty/loading/error.

## 6. الترتيب بعد اعتماد 2أ

- Step 1: Core widgets/contracts.
- Step 2: lookups + QuickCreate/DI/Routes المطلوبة لـCAT-02 فقط؛ لا CAT-01 list Repository/Cubit.
- Step 3: CAT-02 W1/W2/T1 وعقود الحفظ/dirty-state.
- بعد Step 3: CAT-01 Products List Repository/Cubit/Widgets، مع إعادة استخدام العقود دون ازدواج.

## 7. حدود هذه الدراسة

هذا تسليم معماري أولي مبني على ملفات Core ومسارات Features الظاهرة في شجرة vscode. لا ندعي أن جرد كل مستهلك QuickCreate في المشروع قد اكتمل؛ على الفريق استكمال grep/code-reference audit لكل منتقي ومكان إضافة قبل تعميم العقد أو إعلان Step 0 مغلقاً بالكامل. لا تغييرات Flutter/SQL في هذا التسليم.
