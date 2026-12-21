## دفعة 2026-12-19 — عقود A-76/B-75/B-73/B-71

> **ملحق متابعة 2026-12-20:** أضيفت RPC الذرية لمسودات فواتير الشراء `save_purchase_invoice_draft(p_invoice_id, p_header, p_items)`، وأُصلح شرط تكلفة الرصيد الافتتاحي إلى `unit_cost > 0`، وأضيف حارس فرع/نشاط مستودع بند الشراء. كما قُوّي `erp.protect_posted_children()` ليشترط دور postgres مع `erp.sys_active()`. تفاصيل الإصدارات وحدود التحقق في [سجل 2026-12-20](applied_migrations/2026-12-20/README.md). لا يوجد حتى الآن اختبار HTTP/PostgREST بـJWT حقيقي.

## متابعة B2 — حفظ فاتورة الشراء والحقول المحسوبة (2026-12-20)

`POST /rest/v1/rpc/save_purchase_invoice_draft`:

- `p_invoice_id`: null للإنشاء، أو معرف مسودة قائمة للتعديل.
- `p_header`: `supplier_id, branch_id, currency_id, exchange_rate, invoice_number, invoice_date, due_date, discount, notes`.
- `p_items`: مصفوفة كاملة؛ لكل بند `id` اختياري، `variant_id, warehouse_id, quantity, unit_cost, discount, tax_rate_id, tax_amount, notes`.
- لا ترسل `subtotal, tax, total_amount, total_base, doc_status, payment_status, posted_at` في الرأس، ولا `total_cost, purchase_invoice_id` في البند. هذه حقول يملكها الخادم.
- في التعديل، أرسل جميع البنود التي تريد إبقاءها؛ البند القائم ذو id يُحدّث، والبند الجديد بلا id يُدرج، والبند القائم الذي لا يظهر في المصفوفة يُحذف. العملية كلها معاملة واحدة.
- النتيجة JSON تشمل `invoice_id, subtotal, discount, tax, total_amount, items`. أعد قراءة المستند بعد نجاح الحفظ لعرض القيم المعتمدة من الخادم.
- عند timeout الإنشاء فقط يمكن البحث عن المسودة باستخدام الزوج الفريد `(supplier_id, invoice_number)`. لا تعاود POST تلقائياً. عند timeout التعديل أعد تحميل المسودة قبل أي محاولة جديدة.


**الحالة:** تأكد وجود migrations الأربعة والـschema الحالية على المشروع الاختباري؛ اختبارات SQL مُحاكى (JWT claims + SET LOCAL ROLE) فقط. ليست REST/PostgREST بـJWT موقّع. لا تنفيذ Flutter في هذه الدفعة.

### A-76 — قراءة أرصدة الطرف حسب نطاق المستخدم

- `GET /rest/v1/v_party_balances` و`GET /rest/v1/party_ledger_entries` يُصفّيان في الخادم بالفرع + القيود العامة. لا تعرض `balance` للمستخدم المقيد كإجمالي الشركة.
- `GET /rest/v1/v_party_balances_by_branch?select=party_id,party_name,party_type,currency_id,currency_code,branch_id,total_debit,total_credit,balance,last_entry_date,entries_count&party_id=eq.10`. INVOKER؛ يمكن تصفية الفروع في الخادم مع احترام RLS؛ `branch_id=is.null` يطلب القيود العامة؛ -1 شذوذ مصدر معروف مفقود/بلا فرع (مدير النظام فقط). لا تتعامل مع أي نوع مصدر مستقبلي كآمن دون تدقيق A-76.
- الطرف: balance = total_debit − total_credit لكل عملة. مثلاً زبون عليه 100 → +100، مورد له علينا 100 → -100، طرف بالدورين صافي +100 − 70 = +30؛ سلفة زبون مقبوضة سالبة؛ المرتجعات/الدفعات تخفض أثر الأصل. الحساب المالي: balance = total_in − total_out؛ موجب متاح، سالب عجز؛ حساب موجود بلا حركة يعيد 0.
- غياب صف الطرف لا يعني 0. لا جمع بين العملات أو إعادة حساب محاسبي في Flutter. ارفع إخفاء الأرصدة فقط بعد التحقق المناسب REST/JWT للنطاق، ولا تتجاوز RLS. تسجيل نوع القيد والفرع ضروري في A6/A7.

### B-75 — الحفظ الذري للطرف والدور

`POST /rest/v1/rpc/save_party_role`:

```json
{
  "p_party_id": null,
  "p_party": {"name": "زبون جديد", "party_type": "PERSON", "phone": "0911", "code": "CUST-100"},
  "p_role": "CUSTOMER",
  "p_role_id": null,
  "p_role_data": {"credit_limit": 100, "credit_limit_currency_id": 1},
  "p_addresses": [{"label": "المنزل", "address": "...", "is_default": true}]
}
```

- p_party_id=null ينشئ طرفاً (name وparty_type إلزاميان)، وإلا يحدد طرفاً موجوداً. p_party=null لا تعديل له. p_role= CUSTOMER أو SUPPLIER؛ p_role_id=null ينشئ دوراً، وإلا تعديل دور يخص نفس الطرف. مفاتيح غائبة تبقى كما هي؛ مجهولة ERP22.
- p_party: code, party_type (PERSON/COMPANY), name, phone, whatsapp, email, address, is_active, expected_updated_at.
- CUSTOMER p_role_data: customer_code, credit_limit, credit_limit_currency_id, default_price_list_id, is_active, expected_updated_at. الحد ≥0 وعملته فعالة ومطلوبة معه ومنازله ≤ decimal_places.
- SUPPLIER p_role_data: supplier_code, company_name, payment_terms_days (0..3650), default_currency_id (فعالة إن حددت), is_active, expected_updated_at.
- p_addresses للزبون فقط، ≤50؛ id, label, city, address, phone, is_default. id لتعديل جزئي لنفس الزبون، بدونه إدراج ويلزم address. لا حذف صريح أو ضمني. أكثر من افتراضي في الحمولة ERP22؛ الافتراضي الجديد يلغي القديم في المعاملة نفسها.
- النتيجة: `{party_id,role,role_id,party_updated_at,role_updated_at,addresses:[{id,label,city,address,phone,is_default}]}`؛ عناوين المورد []. احتفظ بنسختَي updated_at وأرسلهما خاماً في expected_updated_at داخل كائني الطرف والدور عند تعديل كل منهما. النسخة اختيارية خادمياً؛ Flutter يستخدمها في التعديل. التعارض ERP33 (مقارنة ms). قفل advisory لنفس الطرف؛ لم يُقَس تنافس جلستين.
- parties.manage للحفظ الكامل؛ purchasing.create فقط لدور SUPPLIER لطرف موجود ومرئي (p_party=null وp_addresses=null، يحتاج parties.view أو ما يعادله)، بلا إنشاء طرف أو تعديل الطرف. الخطأ ERP16 لعدم الصلاحية، ERP22 بيانات/طرف غير مرئي أو تكرار دور (details=role_exists;role_id=N) أو عنوان غير تابع، 23505 تكرار code/customer_code/supplier_code، 23503 FK. RLS باقية، لا anon.
- لا retry تلقائي لإنشاء طرف بعد timeout: حتى code فريد يمنع تكرار الصف لكنه لا يجعل الإرجاع idempotent. تحقق من وجود الطرف والدور وأعد تحميل النسخ. استبدل الحفظ المرحلي في A3 بالـRPC عند تنفيذ العميل؛ لا حذف يدوي عند فشل المعاملة. quick_add_customer للإضافة السريعة لا للنموذج الكامل.

### B-73 — المجاميع في فاتورة الشراء

`subtotal = Σ(round(quantity × unit_cost,4) − purchase_invoice_items.discount)` (صافي من خصومات البنود)، `discount` خصم رأس الفاتورة وحده، `tax = Σ(tax_amount)`، `total_amount = subtotal − discount + tax`. خصم الرأس يُوزَّع نسبةً إلى صافي البنود مرة واحدة. اختُبر خصم بند 100 من 1000 ورأس 50 → subtotal=900، total=850 (قبل الضريبة). الإجمالي قبل خصومات البنود في subtotal يرفض ERP22 عند عدم التطابق خارج سماحية 0.01؛ لا ترحيل.

- total_cost بعد الترحيل = صافي البند + ضريبته؛ لا يتضمن حصة خصم الرأس. قيمة تكلفة المخزون الفعلية من stock_movements.unit_cost. فرق التقريب المقبول ≤0.0001 × quantity لكل بند.
- قرار المالك: لا تغيير جسم post_purchase_invoice؛ صحح حاسبة B2 وpayload، ثم فعّل خصومات البنود بعد اختبارها، واعتمد القيم المعاد قراءتها من الخادم. 5/5 SQL مُحاكى، لا تحقق REST.

### B-71 — حالات المستندات

- عند POST /rest/v1/payments الافتراضي status=DRAFT (أرسل DRAFT صراحة أو Prefer: missing=default حسب الحاجة). لا ترسل null. حفظ رؤوس purchase_invoices (doc_status) وpurchase_returns وstock_transfers (status) DRAFT فقط خارج السياق الموثوق. كل تغيير فعلي مباشر للحالة يُرفض ERP02 (حتى ERP SUPER_ADMIN)، بما في ذلك APPROVED/IN_TRANSIT/RECEIVED؛ نفس القيمة لا تعد انتقالاً، الحراس القائمة وRLS تبقى فعالة.
- للانتقال استخدم `POST /rest/v1/rpc/` مع `post_payment(p_payment_id)`، `reverse_payment(p_payment_id,p_reason)`، `post_purchase_invoice(p_invoice_id)`، `post_purchase_return(p_return_id)`، `approve_transfer(p_transfer_id)`، `ship_transfer(p_transfer_id,p_items)`، `receive_transfer(p_transfer_id,p_items)`، `cancel_transfer(p_transfer_id)` (DRAFT أو APPROVED). لا RPC لعكس مرتجع شراء مرحّل؛ لا PATCH كبديل.
- ERP02 انتقال محظور؛ ERP16 تفويض RPC؛ ERP01 مستند مقفل؛ ERP03 بنود مقفلة؛ ERP22 حالة/مدخل غير صالح. لا إعادة ترحيل أعمى بعد timeout. لا كشف sys_begin، ولا DML للحركات. stock_adjustments لم يُعدل. B-70 حفظ المسودة الذري لاحقاً دون تغيير status من الحمولة.

### حالة التحقق

SQL مُحاكى: A-76 اختبارات الفروع والأدوار/anon، B-75 23/23، B-73 5/5، B-71 119/119؛ ROLLBACK وعدم بقاء fixtures بحسب التقارير. فحص الكتالوج أثبت العقود البنيوية. REST/JWT حقيقي لجميع الحالات غير متحقق؛ لا تختزل القبول إلى SQL owner أو CI. [الملفات والقرارات والحدود](applied_migrations/2026-12-19/README.md).
