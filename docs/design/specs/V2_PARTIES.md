# V2 — الأطراف: الموردون والزبائن (S12/S13/S24)

## 1. معلومات الشاشة
- الوحدة: parties؛ مساران مستقلان للقائمة والنموذج والتفاصيل: /parties/suppliers، /parties/suppliers/new، /parties/suppliers/:id؛ ونظائرها تحت /parties/customers.
- ويب متجاوب online فقط؛ مواصفة قبل الكود، 2026-12-19.
- الطرف سجل موحّد؛ دور المورد/الزبون مستقل عنه. لا إدارة موظفين/ملاك ولا إضافة كاشير سريعة ولا POS.

## 2. الهدف
تمكين إنشاء أو تحويل طرف مرة واحدة، حفظ شروط المورد والعملة الافتراضية أو حدّ ائتمان الزبون وعناوينه، عرض رصيد كل عملة من الخادم، وإدارة ملاحظات المورد. لا نجاح قبل تأكيد استجابة الخادم وإعادة القراءة.

## 3. المراجع
S12، S13، S24؛ S34 للرصيد فقط؛ I-04/I-06/I-08/I-09/I-12/I-14/I-15، DATA_MODEL §tables/views/RLS، SUPABASE_API_INTEGRATION، GET_MY_ACCESS، FEATURE_CHECKLIST، CORE_MAP، DESIGN_SYSTEM، SCREEN_BUILD_PLAYBOOK. خريطة التنقل لا تتغلب على عقد RLS. المرجع snapshot 2026-12-02 ليس تحققاً حياً.

## 4. الصلاحيات
| العملية | صلاحية وشرط |
|---|---|
| قائمة/بيانات الطرف | parties.view + صلاحية دور القراءة الفعلية (RLS parties نفسها) |
| قراءة suppliers | parties.view أو purchasing.view أو accounting.view؛ لا تجاوز RLS عند embed parties |
| قراءة customers | parties.view أو sales.view أو sales.create أو accounting.view؛ لا عرض حقول طرف محجوبة |
| إنشاء/تعديل party بالكامل | parties.manage |
| إنشاء/تعديل دور supplier لطرف موجود | parties.manage أو purchasing.create، يلزم طرف مقروء ومختار؛ لا كتابة parties بـpurchasing.create منفردة |
| إنشاء/تعديل دور customer وعناوينه | parties.manage |
| ملاحظات المورد | قراءة purchasing.view أو parties.view؛ كتابة purchasing.create أو parties.manage |
| رصيد الأطراف | صلاحيات ledger وفق DATA_MODEL (parties.view/accounting.view/finance.view/reports.view)، والنتيجة RLS-filtered |
| الكاشير | لا إنشاء كامل ولا حقول ائتمان/قائمة أسعار/تعطيل؛ quick_add_customer خارج النطاق |

المصدر get_my_access؛ فشل تحميله يمنع كل فعل. واجهة readOnly واضحة وإخفاء الأفعال غير المصرح بها مع سبب رفض. في استعلام دور مقروء لكن طرفه مفقود بسبب RLS، لا تفترض اسماً ولا تعرض بيانات من endpoint آخر لتجاوز السياسة.

## 5. التدفقات
- قائمة الموردين: البحث بالاسم/الشركة/الهاتف/الرمز، اختيار صف، تفاصيل الطرف ودوره، رأس الرصيد بكل عملة، تبويب الملاحظات.
- جديد: «طرف جديد» لمن يملك parties.manage أو «تحويل طرف موجود» بالبحث الخادمي؛ حفظ ذري عبر save_party_role (B-75)، مع عدم إنشاء طرف ثانٍ عند إعادة المحاولة.
- زبون جديد: الهاتف أول حقل بحث؛ النموذج الأساسي + الائتمان والتسعير + العناوين. يمكن اختيار طرف موجود (مورد مثلاً) دون نسخ سجل الطرف.
- تعطيل الدور فقط بعد التأكيد؛ لا تعطيل الطرف الآخر ولا حذف سجل غير مسودة.
- ملاحظة: نوع من enum المقيد، نص مطلوب، فاتورة اختيارية مقروءة مخصصة للمورد فقط إن كانت مرئية وفق RLS؛ OPEN ثم حل RESOLVED مع resolved_at UTC، وإعادة فتح OPEN مع null؛ لا إخفاء فشل.
- الحفظ المستهدف ذري عبر save_party_role؛ فشل خطوة يلغي المعاملة. عند timeout تحقق من وجود الطرف/الدور قبل retry واحفظ الإدخال؛ ERP33 يستدعي إعادة تحميل الطرف والدور. مسار Flutter المرحلي القديم لم يعد العقد المستهدف؛ إن بقي حتى ترحيله أظهر فشل الحفظ الجزئي وأعد القراءة بلا INSERT مكرر أو حذف party.
- حفظ العناوين وتبديل الافتراضي ذري عبر save_party_role؛ ≤50 عنواناً، لا حذف صريح أو ضمني. قيد at-most-one من القاعدة؛ لا فرض وجود default.

## 6. البيانات
| المصدر | حقول الاستخدام | العلاقة |
|---|---|---|
| parties | id, code, party_type, name, phone, whatsapp, email, address, is_active | الطرف الواحد يمكن أن يحمل دورين |
| suppliers | id, party_id, company_name, supplier_code, payment_terms_days, default_currency_id, is_active | unique party_id, supplier_code |
| customers | id, party_id, customer_code, credit_limit, credit_limit_currency_id, default_price_list_id, is_active | unique party_id, customer_code, credit limit check |
| customer_addresses | id, customer_id, label, city, address, phone, is_default | partial unique one default |
| supplier_notes | id, supplier_id, purchase_invoice_id, type, note, status, created_by, created_at, resolved_at | resolved status iff resolved_at present |
| currencies / price_lists | id, name, code, is_active والعملة/التقريب عند الحاجة | read-only lookup مستقل داخل parties |
| v_party_balances | party_id, currency_id/code, total_debit, total_credit, balance, last_entry_date | invoker؛ حسب نطاق المستخدم، لا جمع عملتين |
| purchase_invoices | id, supplier_id, document number/date وفق العقد الفعلي | lookup للملاحظة فقط، لا استيراد من B |

الخادم يحسب الرصيد من ledger؛ Money للتنسيق الدقيق فقط. لا تحويل العملة ولا تعديل الرصيد من الشاشة. لا تفترض صفر من غياب صف محجوب أو فشل القراءة. A-76 وثّق الإشارة: موجب الطرف مدين لنا، سالب نحن مدينون له، صافٍ للدورين. اعرض الرصيد ضمن نطاق المستخدم (الفروع + العام)، لا الإجمالي العام؛ استخدم v_party_balances_by_branch عند عرض الفروع. لا إظهار restricted totals قبل REST/JWT والتحقق من النطاق؛ عند تعذره «—» وسبب مرئي.

## 7. المعلومات
الاسم/الشركة والهاتف أولاً، الرصيد لكل عملة (لا دمج)، حالة الدور، حد ائتمان للمدير فقط في الزبائن، شروط السداد/العملة في المورد. تفاصيل العنوان والملاحظات داخل تبويبات لا ازدحام القائمة. لا معرفات داخلية أو audit actor معرّفاً رقمياً ما لم يطلبه التدفق.

## 8. الإجراءات
فتح التفاصيل، إنشاء/تحويل، تعديل/تعطيل دور، إضافة/تعديل عناوين، اختيار افتراضي، إنشاء ملاحظة/حل/إعادة فتح. تأكيد التعطيل، حفظ disabled أثناء أي mutation. لا حذف جماعي ولا طباعة/تصدير. REST فشل ERPxx/23505 مترجم، ApiException.details عند الحاجة. لا زر غير مربوط؛ الغائب معطل بسبب مرئي برقم B.

## 9. المكونات
AppDataTable للحالات والتجاوب، AppRowActions للأفعال المصرح بها، FormPageTemplate للنموذج متعدد الأقسام، AppFormDialog للعنوان/الملاحظة، AppEntityPicker/منتقي قراءة خاص بالميزة وفق CORE_MAP وQUICK_CREATE_CONTRACT، Core chip/status/empty/error/loading/confirmation، AppField/المحرر العددي الدقيق. إنشاء الكيان المركب Route وليس QuickCreateLauncher. لا Core جديد قبل التحقق من الفجوة.

## 10. البحث والفرز
search debounce 300ms، latest wins، escape %/_ عبر PostgrestValue؛ استعلام/ترقيم خادمي دائماً. المورد company/name/phone/code، الزبون phone/name/code، فلاتر الحالة والنوع حسب قابلية backend، الملاحظات OPEN/RESOLVED. SortCriteria D-SORT-01..04 + id tie-break؛ لا فرز للرصيد أو أي حقل غير مدعوم خادمياً. إعادة page 1 عند تغيير الاستعلام. 25 افتراضي؛ 10/25/50/100؛ total من count الخادم. لا إحصاءات من صفحة جزئية.

## 11. القوائم
صف بهوية role.id، الاسم/الهاتف أولاً، الشركة في supplier، حالة الدور، أرصدة currencies من الخادم، الائتمان إن مسموح؛ على الهاتف Card من مكونات Core مع نفس الأفعال والبيانات المقروءة. الفلاتر تبقى متاحة؛ لا local filtering.

## 12. النماذج
parties: PERSON/COMPANY، name.trim غير فارغ <=200، phone/whatsapp <=50، email <=150، address اختياري؛ code nullable داخلي حسب المرجع، لا توليد تلقائي مزيّف. المورد company_name <=200، supplier_code <=50 unique، payment_terms_days nullable/default 0 وint (0..3650)، default_currency_id nullable. الزبون customer_code <=50 nullable/unique، credit_limit اختياري دقيق numeric(20,4) غير سالب ويتطلب عملة فعالة، دقة ≤ decimal_places، default_price_list_id nullable. عناوين label<=50، city<=100، address.trim غير فارغ، phone<=50، default واحد بحد أقصى. الملاحظات MISSING_ITEM/WRONG_COLOR/INVOICE_ISSUE وفق S24؛ note مطلوب وstatus مضبوطان لا نص حر. لا حفظ أثناء الطلب، تأكيد الخروج عند وجود تغييرات غير محفوظة، إبقاء الإدخال عند خطأ.

## 13. حالات العرض
Initial/loading: Core skeleton؛ content؛ empty/no results منفصلان؛ error مع retry؛ Permission Denied fail closed؛ readOnly للقراءة المسموحة؛ mutation lock؛ inactive role؛ partial save banner مع إعادة القراءة. الرصيد فشل مستقل لا يخفي تفاصيل المورد/الزبون؛ لا يحول إلى صفر.

## 14. التنقل
قائمة → new/:id → حفظ يعيد role.id للـcaller مع حفظ حالة النموذج المستدعي وفق CAT-02. فتح كشف الحساب في A7 عند وجود route في الفرع الأساس؛ روابط الفواتير إلى B نص فقط حتى route على vscode (تسجل). عند تعطيل/حل ملاحظة reload صريح؛ لا realtime.

## 15. التجاوب
360: قائمة بطاقات، نموذج عمود؛ 600: فلاتر قابلة للطي، نموذج مرن؛ 900: جدول/نموذج بأقسام مناسبة؛ 1200: جدول كامل ورأس بيانات + رصيد. لا أبعاد حرفية؛ AppDataTable حسب مساحة الحاوية، حقول طويلة تلتف/تختصر بطريقة Core. حالات مستقلة 4 × RTL/LTR × Light/Dark.

## 16–18. الاتجاه والثيم وCore
context.ui ونظام التصميم حصراً، ar/en AppKey، أرقام غربية I-04/قرار-77، لا raw Icon أو TextFormField أو ألوان حرفية. استخدام directionality الطبيعي؛ اختبار نص طويل ومبالغ منازل عشرية متعددة. لا توكنز موازية ولا Core copy.

## 19. API
GET roles مع embed parties ضمن RLS وRange/count؛ GET currencies/price_lists للمنتقي؛ GET v_party_balances لمجموعة ids من الصفحة/لطرف؛ GET addresses حسب customer_id؛ GET notes حسب supplier_id/status مع Range. POST /rpc/save_party_role للطرف والدور والعناوين؛ POST/PATCH notes مستقلة؛ لا DELETE party/customer/supplier. احفظ party_updated_at وrole_updated_at، وأرسلهما expected_updated_at؛ ERP33 ترجمة وإعادة تحميل. لا retry تلقائياً بعد timeout. quick_add_customer لا يصلح للنموذج الكامل. B-75 مطبّق SQL مُحاكى فقط؛ العميل لم يُرحَّل والتحقق REST/JWT مطلوب.

## 20. القرارات والفجوات
- RLS أولاً: من يملك purchasing.create فقط لا ينشئ party مباشرة؛ يمكنه تحويل طرف مقروء. B-75 يقبل هذا المسار لطرف موجود ومرئي دون تعديل party أو عنوان.
- لا حذف طرف بعد فشل دور؛ RPC يضمن rollback، والإنشاء ليس idempotent. لا فرض تطابق الهاتف كقيد فريد عام؛ quick_add_customer خاص بمسار البيع.
- روابط B وA7 معلقة حتى routes في vscode. لا اشتراط invoice للملاحظة.
- اتجاه balance موثق في A-76؛ scope/REST/JWT يبقيان شرط قبول. راجع عقد API.

## 21. خطة التحقق
Domain model/validation Money exact، mapper/remote query RLS-safe، repository atomic failure/reload/ERP33/duplicate/default address/notes timestamp (مع الحفاظ على اختبارات fallback المرحلي إلى حين الترحيل)، Cubit latest wins/permissions/mutation lock، DI/routes/localization، tests widget independent 16 matrix/loading/error/permission/readOnly. لا تعطيل اختبارات architecture. Flutter CI analyze+5 shards على SHA محدد. قبول المالك: JWT بالأدوار السبعة، ERP16، نطاق الفرع، كل حالات unique/credit/addresses، role conversion، S13-AC1 مع B، لا ازدواج بالـretry، وعرض الرصيد مع عملات متعددة/رفض ledger. الصورة البصرية وREST/JWT/RLS NOT_VERIFIED.

**الحالة:** مواصفة تنفيذية مبنية على قرارات المالك؛ لم يُعلن تنفيذ A3 أو قبولها.
