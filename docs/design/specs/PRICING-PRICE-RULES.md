# PRICING — قواعد التسعير

- الحالة: مواصفة تنفيذية أولية؛ 2026-12-10.
- المسار: `/pricing/price-rules`.
- المراجع: S57 وS09 وCAT-04 (مرجع غير متاح في الشجرة المقروءة)، `DATA_MODEL.md` §price_rules.
- Core: `CrudListConfig + CrudListScreen`, `CrudEditorDialog`, `PagedListCubit`, `AppEntityPicker`.

## الهدف والصلاحيات
إدارة قواعد اشتقاق سعر البيع من أساس التكلفة. القراءة تتطلب `pricing.manage` أو `costs.view`؛ الكتابة حصراً `pricing.manage`. شاشة costs.view فقط للقراءة دون أي إجراءات كتابة.

## نموذج البيانات
`price_rules`: name(150), code(50 unique), calculation_method(markup/margin), percentage numeric(8,4), cost_basis(last_purchase/average), nullable product_type_id/category_id/brand_id/product_id, nullable price_list_id/target_currency_id, priority integer, is_active. النطاق مشتق من معرّفات nullable، ولا يوجد scope_type محفوظ.
قاعدة قديمة تحمل أكثر من معرّف نطاق تعرض كل ارتباطاتها ولا تُحوّل تلقائياً إلى نطاق واحد. لا يمسح تغيير النموذج أي معرف إلا بعد اختيار صريح من المستخدم لنوع نطاق جديد.

## القائمة
الأعمدة: الأولوية، الاسم، الطريقة، النسبة، أساس التكلفة، النطاق، قائمة الأسعار، الحالة.
البحث الخادمي: name/code. الفلاتر الخادمية: calculation_method، cost_basis، price_list_id، scope type، is_active. اختيار القائمة يمسح فلتر العملة والعكس. الفرز الخادمي: priority افتراضياً، name، percentage، created_at. كل تغيير يعيد الصفحة إلى 1. حالات loading/empty/no-results/error/refresh-failure/read-only.
التحذير عن التعارض يعرض عند وجود قاعدتين فعالتين بنفس معرّفات النطاق والقائمة أو العملة والأولوية؛ الفحص خادمي ولا يستبدل القيد أو يمنع الحفظ.

## المحرر — ثلاث خطوات
1. الأساسي: name(150)، code(50 unique)، is_active.
2. الحساب: calculation_method، percentage >= 0؛ وفي margin يجب أن تكون أقل من 100. cost_basis الافتراضي last_purchase وإلا average.
3. التطبيق: scope type (الكل/نوع منتج/تصنيف/ماركة/منتج) ثم منتقٍ واحد مناسب؛ price_list_id اختياري؛ target_currency_id مخفي وغير مستخدم في resolve_price؛ priority عدد صحيح.
عند اختيار نوع نطاق جديد تُمسح بقية معرّفات النطاق. إذا فتح المستخدم قاعدة legacy متعددة النطاقات، تظهر كل قيمها كما هي ويُمنع حفظ تعديل النطاق ما لم يحدد المستخدم صراحةً نطاقاً واحداً أو يقرر الاحتفاظ بالحالة متعددة النطاقات دون تغيير. لا يوجد scope_type column في DB.
المعاينة الحية: تكلفة 100؛ markup = c×(1+p/100)، margin = c/(1−p/100). تُطبّق rounding_increment ثم decimal_places من عملة قائمة الأسعار المحددة؛ rounding_method يُتجاهل. لا تعرض سلوك UP/DOWN في المعاينة؛ هذا غير مدعوم حالياً. لا تعرض تكلفة فعلية ولا بيانات تكلفة للمستخدم الذي لا يملك costs.view؛ المثال ثابت فقط.
إجراءات: تعديل، تكرار مع رمز جديد، إيقاف/تفعيل، حذف بتأكيد.

## اتجاه الأولوية / resolve_price — تم التحقق من Supabase
- السعر الصريح الساري للمتغير يتقدم أولاً؛ بعده تُختار قاعدة واحدة.
- ترتيب القواعد: priority تصاعدياً (الأصغر يفوز) قبل specificity؛ وعند التساوي: product ثم category ثم brand ثم product_type ثم id.
- ربط القاعدة بقائمة أسعار لا يمنحها أفضلية عند تساوي الأولوية؛ تعرض الواجهة هذا التحذير صراحةً.
- إذا اختيرت قاعدة ولم تتوفر لها التكلفة المطلوبة، لا ينتقل المحرك إلى قاعدة تالية ولا يعيد سعراً.
- target_currency_id غير مستخدم في resolve_price، لذلك لا يظهر في المحرر.
- set_variant_cost يحدّث average_cost وlast_purchase_cost معاً.
- التقريب يستخدم rounding_increment أو decimal_places ويتجاهل rounding_method. لا تعرض المعاينة سلوك UP/DOWN؛ هذه فجوة معروفة.

## Responsive وRTL
360/600/900/1200، RTL/LTR، Light/Dark. المحرر يتدرج دون تغيير ترتيب خطواته؛ المنتقيات من Core. النصوص AppKey ar/en.

## الاختبارات
Cubit: query serialization للخادم، الفلاتر/الفرز/الترقيم، تحذير التعارض، preserve stale rows.
Form: الحدود والعمليات الحسابية، scope reset، legacy multi-scope preservation، target_currency conditional، duplicate code، field errors 23505/23503، منع الكتابة لغير pricing.manage.
Widget: خطوات المحرر، المعاينة، التحذير، الحالات/read-only، والأحجام/RTL المذكورة.

## غير متحقق
- اتجاه وترتيب حل الأولوية في `resolve_price`؛ تعريف الجسم لم يكن متاحاً.
- وجود بيانات legacy متعددة النطاقات في البيئة الحية؛ النموذج يسمح بتعدد nullable FKs.
- CAT-04 غير موجود ضمن الملفات المقروءة.
