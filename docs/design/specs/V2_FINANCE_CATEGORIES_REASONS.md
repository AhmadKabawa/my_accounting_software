# V2 A5 — فئات المصروفات وأسباب الدفع

## الحالة والنطاق
هذه مواصفة A5 فقط على فرع مستقل مبني على `integration/v2-intake-print-picker-combined`. لا تعيد تنفيذ A0–A4، ولا تملك ملفات B. لا تتضمن SQL أو migrations؛ العقد أدناه من `docs/backend/DATA_MODEL.md` و`SUPABASE_API_INTEGRATION.md`.

## عقد البيانات
### expense_categories
- `id` (معرّف الخادم)، `name` (مطلوب، varchar(100))، `code` (varchar(50)، nullable وفق DATA_MODEL)، `gl_account_id` (nullable FK إلى `gl_accounts.id`)، `is_active` (true افتراضياً).
- UNIQUE(`code`). لأن code nullable، لا تفترض أن كل سجل يحمل رمزاً؛ يجب عرض حالة NULL دون اختراع رمز.
- القراءة مفتوحة وفق RLS الموثق؛ الكتابة تتطلب `accounting.manage` أو `finance.manage`.

### payment_reasons
- `id`، `code` (مطلوب، varchar(50))، `name` (مطلوب، varchar(150))، `applies_to` (مطلوب، varchar(20))، `payment_type` (nullable varchar(30))، `gl_account_id` (nullable FK إلى `gl_accounts.id`)، `is_active` (true افتراضياً).
- UNIQUE(`code`).
- CHECK: `payment_type IS NULL OR payment_type IN ('SUPPLIER_PAYMENT','CUSTOMER_RECEIPT','EMPLOYEE_PAYMENT','OWNER_WITHDRAWAL','OWNER_CONTRIBUTION','REFUND')`.
- قيم `applies_to` الموثقة فقط: `PAYMENT`, `EXPENSE`, `ADJUSTMENT`.
- القراءة مفتوحة؛ الكتابة تتطلب `accounting.manage` أو `finance.manage`.

## قواعد التطبيق
1. استخدم Core `CrudListScreen` و`AppFormDialog` بعد فحص التواقيع الفعلية؛ لا تبنِ إطار CRUD موازياً.
2. البحث والفرز والترقيم من PostgREST/server-side فقط، مع استخدام أعمدة مسموحة وstable tie-breaker على `id`.
3. تغيير `is_active` يتطلب تأكيداً، ثم إعادة قراءة القائمة؛ لا حذف ولا تغيير حالة مستندات.
4. ترجمة SQLSTATE `23505` إلى رسالة تكرار مفهومة دون الاعتماد على اسم constraint.
5. منتقي GL يعرض الحسابات الفعالة والقابلة للترحيل فقط؛ يجب أن يستند إلى أعمدة `gl_accounts` الموثقة `is_active` و`is_postable`.
6. Lookup/Picker أسباب الدفع يرشح محلياً/خادمياً وفق `applies_to` و`payment_type`، ولا يعرض غير النشط. لا يكتب إلى `payments` ولا يضيف `reason_id` إلى B3 في هذه المرحلة.

## تكامل B3
- يعرّف DATA_MODEL `payments.reason_id` كـFK إلى `payment_reasons.id`، كما أن `reason_guard('PAYMENT')` يتحقق من توافق السبب مع سياق الدفع.
- نقطة التسليم المقترحة: واجهة Picker عامة في وحدة A5 تقبل `appliesTo` و`paymentType?` وتعيد كيان السبب/المعرّف فقط.
- لا تعديل على `lib/app/features/finance/payments/**` أو `lib/app/features/purchasing/**` أو `inventory/**` أو `opening_balances/**`. يبقى توصيل `reason_id` في B3 عملاً مستقلاً يستهلك الـPicker بعد جاهزية route/consumer.

## خارج النطاق والمخاطر
- لا قيم افتراضية أو enum محلية إضافية لـ`applies_to` أو `payment_type`.
- لا CRUD عام لـGL؛ مجرد اختيار حساب موجود.
- لا SQL/migration/RPC جديدة. أي تعارض بين DATA_MODEL والقاعدة الحية يوقف التكامل ويُسجل طلب Backend.
- لا ادعاء نجاح JWT/RLS قبل الاختبار التشغيلي للأدوار السبعة.

## معايير القبول
- قائمة ونموذج لكل من الكيانين، CRUD المسموح فقط، بحث وفرز وترقيم خادمي، تأكيد تفعيل/تعطيل، ترجمة 23505، واختيار GL فعال وقابل للترحيل.
- Picker يطابق `applies_to` و`payment_type` ويستبعد غير النشط.
- route `/finance/categories-reasons`، DI ومفاتيح ar/en داخل الميزة وتسجيل مشترك بالإضافة فقط.
- اختبارات Domain/Data/Cubit/Widget وRTL/LTR والثيمين والمقاسات 360/600/900/1200.
- لا يبدأ A6 قبل اكتمال A5 ونجاح Analyze + خمسة shards + CI gate على SHA واحد.
