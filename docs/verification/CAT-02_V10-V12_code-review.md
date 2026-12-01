# CAT-02 — سجل مراجعة الكود والتحقق V10–V12

> آخر تحديث: 2026-11-30. المراجعة جمعت بين الكود على `vscode` وقراءة مباشرة للقاعدة الحية. جميع استعلامات Supabase المنفذة هنا كانت SELECT/قراءة فقط؛ لم تُنشأ حسابات أو تُعدّل بيانات أو سياسات أو مخطط.

## نطاق البيئة التي فُحصت

| العنصر | القيمة |
|---|---|
| Supabase project | `test vaude store with claude` |
| Project ref | `mgtkjmkaydqrugvhplci` |
| الحالة وقت الفحص | `ACTIVE_HEALTHY` |
| PostgreSQL | 17.11 |
| المنطقة | `ap-south-1` |
| قاعدة المقارنة | كود فرع `vscode` |

هذا هو المشروع النشط الذي يحمل اسم VAUDE ضمن المشاريع المتاحة. المشروعان الآخران الظاهران (`vaude test` و`test_influtterr_Project`) كانا متوقفين. إذا لم يكن هذا هو مشروع الاختبار المقصود، فلا تُعمم نتائج قاعدة البيانات على مشروع آخر.

## ملخص الحالة

| البند | النتيجة | الحالة | ما ينقص |
|---|---|---|---|
| P2 / CAT-01 | PR #52 مدمجة في `vscode`، وCI على commit الدمج ناجح وفق سجل المهمة | مثبت | لا إعادة تنفيذ |
| V10 — RLS / MANAGER-AUDITOR-CASHIER | السياسات الفعلية على جداول المنتج وStorage قُرئت؛ القراءة للمصادقين والكتابة تتطلب `catalog.manage`. لكن قاعدة الاختبار لا تحتوي إلا مستخدم Auth واحدًا بدور SUPER_ADMIN؛ لا توجد حسابات فعلية للأدوار الثلاثة | السياسات مثبتة بالقراءة الحية؛ اختبار JWT لكل دور غير منفذ | حسابات اختبار معتمدة ثم اختبار JWT منفصل للقراءة والكتابة على الجداول وStorage |
| V11 — Slug عربي | القاعدة الحية لديها UNIQUE على `products.slug` ولا يوجد CHECK للصيغة. مولّد العربية واختبار وحدته موجودان، لكنهما لا يحققان وحدهما عقد D-02-01 ولا يوجد تدفق إنشاء CAT-02 مثبت | جزئي؛ schema وhelper مثبتان، وتدفق الإنشاء غير مثبت | تنفيذ مولّد العقد الكامل داخل تدفق الإنشاء واختبار uniqueness/retry على قاعدة اختبار معزولة |
| V12 — ERP16/22/27/28/29 | المفاتيح والترجمات موجودة؛ ExceptionMapper يوجه ERP16 إلى PermissionFailure وبقية رموز ERP إلى ValidationFailure. الاختبارات تغطي ERP16 وERP04 ووجود الترجمات، لا mapping فرديًا للرموز الأربعة المتبقية | تنفيذ عام موجود؛ تغطية الاختبار جزئية | اختبارات mapping وعرض واجهة لكل رمز، مع حالات المنتج ذات الصلة |
| فحص أمان Supabase العام | ظهرت 4 ملاحظات حرجة من نوع Security Definer View، و54 تحذيرًا لدوال SECURITY DEFINER قابلة للتنفيذ من authenticated، وتحذير تعطيل حماية كلمات المرور المسربة | ملاحظات مشروع قائمة؛ ليست إثباتًا تلقائيًا لوجود تسريب | مراجعة منفصلة لكل View/RPC وصلاحياتها؛ لا تغييرات ضمن مراجعة CAT-02 |

## V10 — RLS والصلاحيات الحية

### الجداول التي فُحصت

كل الجداول التالية عليها RLS مفعّل:

- `products`
- `product_variants`
- `barcodes`
- `product_images`
- `product_types`
- `attributes`
- `option_sets`
- `product_type_attributes`
- `product_option_values`
- `variant_option_values`

### السياسات الفعلية

- `products`, `product_variants`, `barcodes`, `product_images`, `product_option_values`, `variant_option_values`: سياسة SELECT لـ `authenticated` بشرط `true`; وسياسات INSERT/UPDATE/DELETE تشترط `erp.has_permission('catalog.manage')`.
- `product_types`, `attributes`, `option_sets`, `product_type_attributes`: القراءة للمصادقين؛ الكتابة تشترط `masterdata.manage`.
- دالة `erp.has_permission(text)` تقرأ صلاحيات المستخدم من `users → user_roles → roles → role_permissions → permissions` وتتحقق من نشاط المستخدم والدور، مع استثناء SUPER_ADMIN عبر `erp.is_super_admin()`.
- Storage bucket `product-images` موجود و`public=true`، وحد الحجم 5 MiB والأنواع JPEG/PNG/WebP. سياسات رفع/تعديل/حذف ملفات صور المنتجات تشترط `catalog.manage`. القراءة متاحة للملفات في هذا الـ bucket؛ كون الـ bucket عامًا يعني أن تنزيل الصورة العامة ليس حدًا لخصوصية البيانات.

### مصفوفة الأدوار في القاعدة

الأدوار السبعة نشطة. صلاحيتا `catalog.manage` و`masterdata.manage` ممنوحتان حاليًا إلى MANAGER وPURCHASER وWAREHOUSE وSUPER_ADMIN. لا تظهران ضمن صلاحيات AUDITOR أو CASHIER أو ACCOUNTANT.

عدد مستخدمي Auth في المشروع = 1، وعدد المستخدمين المسندين إلى MANAGER/AUDITOR/CASHIER = صفر لكل دور؛ المستخدم الوحيد مرتبط بـ SUPER_ADMIN. لذلك لم يكن ممكنًا إثبات السلوك عبر JWTs حقيقية للأدوار المطلوبة. لا يجوز وصف V10 بأنه اختبار end-to-end مكتمل.

### حارس التطبيق وقائمة المنتجات

- `buildProductsGoRoutes()` لا يضيف AccessRoutingLogic أو شرط صلاحية على مسار قائمة المنتجات؛ المسار محمي بتسجيل الدخول عبر غلاف التطبيق.
- `ProductsScreen` يمرر `manageAccess: catalog.manage` إلى `CrudListConfig`، لكنه يضبط `showAddAction: false` و`showRowActions: false` و`bulkSelection: false`.
- `CrudListScreen` يستخدم `manageAccess` لتحديد إجراءات الإدارة/التحديد؛ لا يحجب قراءة القائمة بناءً على `canManage`. هذا يطابق قرار D-02-04 للقراءة لأي authenticated والكتابة عبر `catalog.manage`.
- بالتالي، الملاحظة القديمة في §0 التي تفيد بأن حارس المسار يمنع AUDITOR من فتح قائمة المنتجات لا تنطبق على مسار Products الحالي كما هو موصول في `vscode`. يلزم تحديث نص المواصفة/إغلاق الملاحظة القديمة، لا إضافة صلاحية أو تغيير RLS لمجرد تلك الملاحظة.

### بيانات القاعدة ذات الصلة

وقت الفحص: products=4، product_variants=37، barcodes=0، product_images=0، product_types=3. كما أن attributes=1 وproduct_type_attributes=3؛ لذا لم تعد ملاحظة «الجداول فارغة» القديمة صحيحة لهذا المشروع. لكن option_sets=0 وoptions=0، ما يحد من إمكان اختبار قواعد خيارات المنتج فعليًا.

## V11 — Slug

### ما ثبت

- `products.slug` في القاعدة الحية عليه قيد UNIQUE (`products_slug_key`)، ولا يوجد CHECK يفرض نمط slug.
- القيم الحالية للمنتجات الأربعة هي slugs لاتينية فريدة؛ جميعها بيانات موجودة مسبقًا ولا تثبت سلوك تدفق الإنشاء.
- `SlugGenerator.generate` يزيل التشكيل، ويحوّل الحروف العربية والأرقام إلى ASCII، وينظف الفواصل. اختبار الوحدة يغطي `قميص رجالي → qmys-rjaly`.
- يوجد Trigger `erp.product_publish_guard()` على INSERT/UPDATE: يمنع إنشاء المنتج بحالة غير draft عند وجود مستخدم مصادق، ويمنع الانتقال إلى published إذا بقيت خصائص إلزامية ناقصة.

### الفجوة مقابل D-02-01

المواصفة تطلب slug مركبًا من brand slug أو `p`، ثم model_code بعد ASCII إن وجد، ثم لاحقة عشوائية من 6 رموز base36، مع إعادة توليد اللاحقة عند 23505 حتى 3 محاولات. المولّد الحالي أداة transliteration عامة فقط؛ لا يبني هذه الأجزاء ولا يضيف اللاحقة للحالات العادية ولا ينفذ retry عند 23505. الـ fallback الخاص به سداسي عشري عند عدم بقاء نص صالح، وليس بديلًا عن العقد الكامل. كما أن CAT-02 في هذه المرحلة لم يثبت بعد تدفق إنشاء المنتج/الحفظ الشامل.

لم ننفذ INSERT/POST أو duplicate متعمدًا على قاعدة المشروع؛ لا توجد موافقة على كتابة بيانات اختبار في هذه القاعدة. يلزم تنفيذ هذا الاختبار على قاعدة أو فرع اختبار معزول وحساب اختبار معتمد.

## V12 — أخطاء ERP

- `ErpErrorKeys` يحتوي جميع الرموز ERP01–ERP29 مع نص عربي وإنجليزي؛ اختبار الوحدة يقارن مجموعة الرموز مع DATA_MODEL ويتحقق من عدم فراغ الترجمات.
- `ExceptionMapper` يترجم ERP16 إلى `PermissionFailure`، ويحوّل رموز ERP الأخرى إلى `ValidationFailure` باستخدام `ErpErrorKeys.fromCode`.
- الاختبارات الحالية تثبت ERP16 → PermissionFailure، وERP04 → ValidationFailure/النص المترجم، والرمز المجهول إلى النص العام. لا يوجد اختبار mapping مستقل لـ ERP22 وERP27 وERP28 وERP29، ولا تحقق واجهة من عرض كل رسالة ضمن تدفقات CAT-02.
- في القاعدة: `product_option_value_guard` يرفع ERP27 عند مخالفة اختيار single؛ `product_publish_guard` يرفع ERP28 عند نقص الخصائص المطلوبة وERP29 عند محاولة إنشاء منتج غير draft. RPCs الصور ترفع ERP22 للحالة غير الصالحة، وتتحقق من صلاحية `catalog.manage` عبر `erp.require_perm`.

## قيود وملاحظات أمان خارج نطاق إغلاق V10–V12

Supabase Security Issues في المشروع النشط أعادت:
- 4 Views حرجة من نوع SECURITY DEFINER: `v_purchase_items_costs`, `v_sale_items_costs`, `v_stock_movements_costs`, `v_transfer_costs`. جميعها تمنح SELECT لـ authenticated، لكن تعريفاتها تتضمن `erp.has_permission('costs.view')` ونطاق الفرع/المستودع. هذا لا يثبت وحده وجود تسريب؛ مع ذلك فإن Security Definer View قد تتجاوز RLS الأساسية، لذلك يجب مراجعة owner/grants/الاستدعاء واختبار JWT قبل اعتبارها آمنة. وجود `security_barrier=true` لا يساوي `security_invoker=true`.
- 54 دالة SECURITY DEFINER قابلة للتنفيذ من authenticated حسب Advisor. فحصنا RPCs صور المنتج: `attach_product_image` و`delete_product_image` تستدعيان `erp.require_perm(array['catalog.manage'])` داخل جسم الدالة؛ هذا دليل حماية لهذه الدالتين فقط، ولا يغلق مراجعة بقية الدوال.
- حماية كلمات المرور المسربة (HaveIBeenPwned) معطلة في إعداد Auth حسب Advisor.

هذه ملاحظات منفصلة عن CAT-02 ولا تُجرى تغييرات عليها ضمن هذا PR. المرجع: [Supabase Database Linter — Security Definer View](https://supabase.com/docs/guides/database/database-linter?lint=0010_security_definer_view)، [Authenticated SECURITY DEFINER function executable](https://supabase.com/docs/guides/database/database-linter?lint=0029_authenticated_security_definer_function_executable)، [Leaked Password Protection](https://supabase.com/docs/guides/auth/password-security#password-strength-and-leaked-password-protection).

## ما تم التحقق منه وما لم يتم

**تم التحقق بالقراءة الحية:**
1. حالة المشروع النشط ونسخة PostgreSQL.
2. أعمدة جداول المنتجات، تفعيل RLS، السياسات، القيود والفهارس ذات الصلة.
3. تعريفات triggers الأساسية الخاصة بالمنتج والمتغيرات وخيارات المنتج.
4. صلاحيات الأدوار، أعداد حسابات Auth، إعداد bucket وسياسات Storage.
5. أعداد البيانات المرجعية ذات الصلة ونتائج Supabase Security Issues.

**لم يتم تنفيذه أو لا يمكن إثباته بعد:**
1. JWT فعلي لكل من MANAGER/AUDITOR/CASHIER، لأن حسابات هذه الأدوار غير موجودة في المشروع.
2. محاولات HTTP/REST فعلية للقراءة والكتابة لكل دور، أو اختبارات Storage برموز JWT فعلية.
3. اختبار POST عربي أو collision/23505/retry على slug؛ لم نكتب إلى القاعدة.
4. اختبار متكامل لكل ERP22/27/28/29 وعرض رسائلها في واجهة المنتج.
5. إغلاق ملاحظات Security Advisor العامة؛ لم تُجر أي تغييرات.

## خطة الإغلاق

1. اعتماد حسابات اختبار منفصلة للأدوار MANAGER/AUDITOR/CASHIER أو توفير مشروع/فرع اختبار مخصص.
2. تشغيل مصفوفة JWT للقراءة والكتابة على products/variants/barcodes/images وStorage، وتوثيق status/SQLSTATE لكل حالة.
3. تنفيذ D-02-01 في تدفق إنشاء المنتج: بناء slug المركب، لاحقة base36 من 6 رموز، ومعالجة 23505 حتى 3 محاولات؛ ثم اختباره على بيانات معزولة.
4. إضافة اختبارات mapper ورسائل UI للرموز ERP16/22/27/28/29.
5. تحديث نص CAT-02 §0 بشأن حارس قائمة المنتجات؛ قرار D-02-04 متحقق من الكود والسياسات الحالية.
6. فتح مراجعة مستقلة لملاحظات Security Advisor، وعدم تعديل Views/RPC أو Auth settings دون خطة وموافقة.

## مراجع الكود والقاعدة

- PR #52: https://github.com/AhmadKabawa/my_accounting_software/pull/52
- مواصفة CAT-02: `docs/product/CAT-02_product_details.md`
- مخطط القاعدة: `docs/backend/DATA_MODEL.md`
- قائمة المنتجات: `lib/app/features/catalog/products/presentation/pages/products_screen.dart`
- مسارات المنتجات: `lib/app/features/catalog/products/presentation/routing/products_go_routes.dart`
- CrudListScreen: `lib/app/core/presentation/widgets/crud_list/crud_list_screen.dart`
- حارس المسارات: `lib/app/routing/route_guards.dart`
- Slug generator: `lib/app/core/foundation/validation/slug_generator.dart`
- ERP keys: `lib/app/core/localization/keys/erp_error_keys.dart`
- ExceptionMapper: `lib/app/core/error/mappers/exception_mapper.dart`
