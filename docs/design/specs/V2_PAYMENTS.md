# V2 — FIN-01: سندات الدفع والقبض

## 1–5. نطاق وهدف وصلاحيات
- `/finance/payments` و`/new` و`/:id`؛ ويب متصل؛ S30/S31، I-01/04/06–10/12/14، DATA_MODEL payments/lines/allocations وv_open_documents، N-04/N-14.
- تسجيل دفع مورد وقبض زبون وسلفة واسترداد، دون موظف/مالك أو POS. لا payment_number؛ التاريخ والنوع والطرف وid.
- قراءة/إنشاء/ترحيل حسب `finance.payments` ونطاق فرع get_my_access؛ العكس `payment.cancel`. منع فشل الصلاحيات، read-only خارج التشغيل؛ الخادم الحارس.
- اختيار الطرف والفرع → رصيد ومستندات مفتوحة → أسطر وحساب فعال وعملة/مبلغ → تخصيص من الأقدم استحقاقاً → معاينة قبل/بعد → مسودة → تأكيد RPC. استرداد مرتبط بمرتجع، عكس ينشئ سنداً معاكساً لا حذفاً.

## 6–7. البيانات ومعلومات العرض
| المصدر | حقول | الغرض |
|---|---|---|
| payments | type, context, party_id, branch_id, reason_id, status, payment_date, reference_number, reversal_of_payment_id | رأس |
| payment_lines | financial_account_id, currency_id, amount, direction, line_type, method, exchange_rate, reference_number, notes | أسطر |
| payment_allocations | line/document/party refs, debt/source currency and amounts, FX, type | توزيع |
| v_open_documents | doc_type/id/number,date,due_date,remaining_amount,currency,party,branch | مستندات |
| financial_accounts | active, branch, currency, type, GL account | اختيار حساب |
| parties, customers, suppliers, payment_reasons, currencies, rates, v_party_balances | الطرف، أسباب مطابقة، التقريب، FX، الرصيد | lookup قراءة فقط داخل الميزة |

Money فقط؛ الخادم مرجع الرصيد، معاينة غير ملزمة؛ اختلاف العملة يتطلب settled_amount وsource_amount وFX، تقريب من العملة. السلفة بنفس العملة. N-06: v_open_documents لا يخصم المرتجع؛ حدود الدين من الخادم ERP10/خلافه. N-14 NOT_VERIFIED.
 
## 8–12. الإجراءات والقائمة والنموذج
- ListPageTemplate وFilterBar وAppDataView: النوع والطرف والفرع والحالة والتاريخ والحساب؛ بحث مرجع/معرف؛ ترقيم 25 (10/25/50/100)، debounce 300ms، SortCriteria من الخادم. لا جلب جزئي ثم فلترة محلية. لا أنواع الموظف/المالك في الاستعلام.
- AppPageBody، AllocationTable، BalanceStrip، StickySummaryBar، StatusStepper. ترتيب افتراضي حسب due_date ثم doc_date/id؛ تخصيص قابل للتعديل مع حد الدين والصرف واتجاه IN/OUT الصحيح وسبب مطابق.
- الحساب فعال وبعملة السطر، المبلغ موجب، تخصيص كامل للدين أو سلفة، لا ADVANCE_APPLICATION مباشرة (RPC فقط إن استخدمت). السبب/نوع الدفعة وفق ERP17، ERP22، ERP20، ERP10.
- حفظ رأس DRAFT صريح عند INSERT (الافتراضي الحي صار DRAFT؛ B-71 مطبّق)؛ دفعة أسطر ثم تخصيصاتها مع تعويض حذف رأس المسودة؛ تحديث المسودة لا يعدل الحالة، ولا يحذف أسطراً غير متغيرة، وأي فشل جزئي يعيد تحميل المسودة.
- تأكيد قبل post_payment وعكس reverse_payment مع سبب، ومنع العكس المكرر. ERP02/30 إعادة تحميل، ERP16 حجب.

## 13–18. الحالات وتجربة المستخدم
- Loading/Empty/No results/Error/Permission denied/readOnly/Processing وحالة partial save. Empty يوضح غياب مستندات؛ السلفة إن أمكن بقواعد الخادم. لا أزرار شكلية؛ روابط A المعلقة نص مع توثيق.
- 360/600: بطاقات، المبلغ والرصيد والنماذج عمودية؛ 900/1200: جدول وفلاتر وتوزيع بجوار الملخص. RTL/LTR مع أرقام غربية؛ context.ui للألوان والمقاسات؛ فاتح/داكن.
- الطرف والحساب المركبان من شاشاتهما عبر routes فقط عند توفرها؛ لا استيراد Feature آخر. حفظ السياق عند العودة.

## 19–21. الخلفية والاختبارات
- GET /payments وdetail joins، v_open_documents، v_party_balances وlookups. POST/PATCH/DELETE DRAFT فقط. RPC post_payment(p_payment_id), reverse_payment(p_payment_id,p_reason); لا كتابة أرصدة أو قيود أو حالات. B-70 مفتوح؛ B-71 مطبّق SQL مُحاكى، أي تغيير مباشر للحالة ERP02، REST/JWT غير متحقق.
- fake API للـCRUD والرفض والفشل الجزئي؛ Unit للاتجاه والتخصيص والسلفة والعملات والتقريب؛ Cubit حالات الطلب والصلاحيات؛ widgets 16 حالة مستقلة لكل شاشة. REST/JWT وقبول الأدوار السبعة وERP16 والفترة والعكس والتوازن NOT_VERIFIED.
- المواصفة تعيد ترتيب العمل السابق الذي سبق التوثيق؛ لا اعتماد حي أو بصري بعد.
