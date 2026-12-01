# CAT-02 — سجل مراجعة الكود والتحقق V10–V12

> الحالة: مراجعة ساكنة للكود والوثائق على فرع `vscode`. لم يُنفذ اتصال SQL حي في هذه المراجعة؛ لذلك لا تُحوّل أي نتيجة ساكنة إلى إثبات لسلوك قاعدة البيانات أو JWT.

## ملخص الحالة

| البند | النتيجة | الحالة | ما ينقص |
|---|---|---|---|
| P2 / CAT-01 | PR #52 مدمجة في `vscode`، والـ CI على commit الدمج ناجح وفق سجل المهمة | مثبت | لا إعادة تنفيذ |
| V10 — RLS عبر MANAGER/AUDITOR/CASHIER | الوثائق تصف RLS للقراءة والكتابة، لكن لا توجد نتائج JWT فعلية مرفقة أو حسابات الأدوار المذكورة | غير متحقق حيًا | اتصال Supabase، فحص السياسات، ثم اختبارات JWT لكل دور ولكل جدول/Storage |
| V11 — Slug عربي | `SlugGenerator` يترجم العربية إلى ASCII، واختبار الوحدة يغطي مثالًا عربيًا. `products.slug` عليه UNIQUE ولا يظهر CHECK للصيغة في DATA_MODEL | جزئيًا مثبت بالكود/المخطط | التحقق من القاعدة الحية، ثم اختبار POST عربي و23505 وإعادة المحاولة ثلاث مرات في مسار إنشاء المنتج |
| V12 — ERP16/22/27/28/29 | `ErpErrorKeys` يتضمن الأكواد الخمسة بنص عربي وإنجليزي؛ اختبار ERP يثبت ERP16 mapping إلى PermissionFailure | المفاتيح مثبتة؛ التكامل جزئي | اختبار mapping لكل كود، ثم اختبار عرض الرسائل في مسارات المنتج ذات الصلة |

## أدلة مراجعة الكود

### V11
- `lib/app/core/foundation/validation/slug_generator.dart`: transliteration للحروف العربية وإزالة التشكيل، وتوليد صيغة ASCII، مع fallback.
- `test/core/foundation/validation/slug_generator_test.dart`: اختبار `قميص رجالي` إلى `qmys-rjaly`، واختبار شكل slug.
- `docs/backend/DATA_MODEL.md`: جدول `products` لديه UNIQUE على `slug`; لا يظهر CHECK لصيغة slug. هذه وثيقة مستخرجة من القاعدة بتاريخ 2026-11-27 وليست قراءة حية أثناء هذه المراجعة.
- `docs/product/CAT-02_product_details.md` §2 D-02-01: القرار يطلب slug مخفيًا افتراضيًا، قابلًا للتعديل في Advanced، مع suffix base36 بطول 6، وإعادة توليد عند 23505 حتى 3 محاولات. لا يكفي وجود مولّد عام لإثبات أن تدفق الإنشاء يطبق هذا العقد.
- ملاحظة تعارض/توضيح: الوثيقة نفسها §5 تسجل V11 «لم تُنفذ»؛ وهذا متسق مع عدم وجود اختبار POST حي، لكنه لا ينفي وجود أداة التوليد واختبارها.

### V12
- `lib/app/core/localization/keys/erp_error_keys.dart`: الأكواد ERP16, ERP22, ERP27, ERP28, ERP29 معرفة مع نص عربي وإنجليزي.
- `test/core/error/erp_error_test.dart`: يوجد اختبار ERP16 → PermissionFailure واختبار 23505 منفصل. لم يظهر في المقاطع التي تمت مراجعتها اختبار mapping فردي للأكواد ERP22/27/28/29.
- `docs/product/CAT-02_product_details.md` §5 تسجل V12 «لم تُنفذ». التفسير الأدق: المفاتيح موجودة، لكن تغطية التكامل end-to-end غير مثبتة.

### صلاحية قراءة المنتجات
- `docs/product/CAT-02_product_details.md` §2 D-02-04 يقرر: القراءة لأي authenticated وفق RLS، والكتابة catalog.manage فقط.
- نفس الوثيقة §0 و§5 تشير إلى أن حارس المسار يقبل catalog.manage أو masterdata.manage وأن AUDITOR لا يملكهما، بينما RLS تسمح بالقراءة للمصادقين. يجب فحص route guard الفعلي ومطابقته للقرار D-02-04؛ إذا كان الحارس يمنع AUDITOR من فتح القائمة فهذا اختلاف بين التطبيق والسياسة، وليس دليلًا على تسريب بيانات.
- لا يُقترح منح صلاحية جديدة أو تعديل RLS قبل إثبات الحالة الحية ومراجعة القرار.

## خطة إغلاق التحقق

1. الاتصال بمشروع Supabase الصحيح والتأكد من project ref والبيئة (test لا production).
2. استعلامات قراءة فقط لـ `pg_policies`, `pg_class`, `pg_constraint`, تعريفات الدوال/Triggers ذات الصلة، ووجود بيانات attributes / product_type_attributes.
3. عدم إنشاء مستخدمين أو تغيير أدوار أو تنفيذ POST/INSERT على بيانات فعلية دون حسابات اختبار معتمدة.
4. تنفيذ V10 باستخدام جلسات JWT منفصلة لكل دور: SELECT على products/variants/barcodes/images وStorage، ومحاولات كتابة مضبوطة على بيانات اختبار مع تسجيل SQLSTATE والنتيجة.
5. تنفيذ V11 على صف اختبار معزول: slug عربي مباشر، ثم slug مولد، ثم duplicate متعمد لاختبار 23505 وإعادة المحاولة وحدها الأقصى 3.
6. توسيع اختبارات V12 لـ ERP16/22/27/28/29 والتحقق من ترجمة وعرض كل رسالة في واجهة المنتج.
7. تحديث هذا السجل بنتائج SQL/HTTP الفعلية وتاريخ الفحص، ثم إصدار تقرير إغلاق V10–V12.

## العائق الحالي

أداة Supabase غير متصلة بهذه المحادثة حتى الآن. لا توجد نتيجة SQL حي يمكن نسبتها إلى قاعدة البيانات في هذا التقرير. يلزم إكمال اتصال Supabase من واجهة ChatGPT؛ بعدها يمكن استكمال الاستعلامات والاختبارات المسموح بها. لا ترسل مفاتيح service_role أو كلمات مرور في المحادثة.

## مراجع
- PR #52: https://github.com/AhmadKabawa/my_accounting_software/pull/52
- مواصفة CAT-02: `docs/product/CAT-02_product_details.md`
- مخطط القاعدة: `docs/backend/DATA_MODEL.md`
- Slug generator: `lib/app/core/foundation/validation/slug_generator.dart`
- ERP keys: `lib/app/core/localization/keys/erp_error_keys.dart`
