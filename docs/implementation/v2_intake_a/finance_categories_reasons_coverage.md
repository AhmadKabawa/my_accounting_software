# A5 — تغطية الحقول

| الحقل | المصدر/النوع الموثق | العرض/التحرير | التحقق |
|---|---|---|---|
| expense_categories.id | bigint PK | للعرض الداخلي فقط | من الخادم |
| expense_categories.name | varchar(100) NOT NULL | مطلوب، قابل للتحرير | طول 1–100 |
| expense_categories.code | varchar(50), nullable | اختياري؛ NULL يبقى NULL | UNIQUE عند عدم NULL؛ 23505 مترجم |
| expense_categories.gl_account_id | FK nullable → gl_accounts.id | GL picker اختياري | الحساب موجود وفعال وقابل للترحيل |
| expense_categories.is_active | boolean default true | تبديل بتأكيد | إعادة القراءة بعد الحفظ |
| payment_reasons.id | bigint PK | للعرض الداخلي فقط | من الخادم |
| payment_reasons.code | varchar(50) NOT NULL | مطلوب | UNIQUE؛ 23505 مترجم |
| payment_reasons.name | varchar(150) NOT NULL | مطلوب | طول 1–150 |
| payment_reasons.applies_to | varchar(20) NOT NULL | اختيار من PAYMENT/EXPENSE/ADJUSTMENT فقط | لا قيم مخترعة |
| payment_reasons.payment_type | varchar(30), nullable | nullable؛ عند القيمة اختيار من CHECK الموثق | تحقق محلي مطابق للقيد + رفض الخادم |
| payment_reasons.gl_account_id | FK nullable → gl_accounts.id | GL picker اختياري | الحساب موجود وفعال وقابل للترحيل |
| payment_reasons.is_active | boolean default true | تبديل بتأكيد | إعادة القراءة بعد الحفظ |

## استعلام GL
الحقول الموثقة في gl_accounts: `id, code, name, is_postable, is_active` (مع الحقول الأخرى). يقتصر picker على `is_active=true AND is_postable=true`؛ لا يسمح باختيار حساب تجميعي أو غير فعال.

## قيود عامة
لا تعتمد الواجهة على حقول غير مذكورة. لا تستنتج applies_to من payment_type أو العكس. لا تعرض الغياب من RLS كدليل على عدم وجود سجل.
