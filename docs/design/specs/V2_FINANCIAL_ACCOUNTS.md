# V2 — الحسابات المالية (S37)

## 1. معلومات الشاشة والهدف
finance/financial_accounts، المسار /finance/accounts. تجهيز مورد مالي فعّال لمنظومة إدخال البضاعة، بدون تشغيل مسار البيع والمصروفات. توثيق 2026-12-19 قبل البناء.

## 2. المراجع والبيانات والسيناريوهات والإجراءات
DATA_MODEL snapshot 2026-12-02، SUPABASE_API_INTEGRATION، S37، I-04/I-06/I-08/I-09/I-15، GET_MY_ACCESS، CORE_MAP، FEATURE_CHECKLIST.

قائمة/بطاقات من v_financial_account_balances مع بيانات financial_accounts؛ table/نوع الحساب/فرع/عملة/رصيد/حالة. صلاحية قراءة الحسابات حسب RLS؛ قراءة رصيد حركة من view invoker لا تكفيها finance.manage وحدها؛ تتطلب صلاحية financial_transactions (finance.view/accounting.view/reconcile.cash/reports.view) مع رؤية الحساب، وإلا «—»؛ لا اعتبار صف محجوب صفراً. الرصيد من الخادم مع Money وcurrency_id. 
نموذج الفصل CASH/BANK: اسم مطلوب <=150، exactly one source FK مطابق النوع، قائمة مصدر فعال ومقروء غير مستخدم بقدر الإمكان، unique الخادم الحارس النهائي. CASH: cashbox_accounts.currency_id + cashboxes.branch_id. BANK: bank_accounts.currency_id + branch_id. العملة والفرع مشتقان من المصدر، للعرض فقط وغير قابلين للتحرير، لا foreign id يدخله المستخدم مباشرةً. type/source/currency/branch ثابت بعد الإنشاء حفاظاً على دلالة الحركات؛ تعديل name وgl_account_id والتفعيل فقط. المنتقي gl_accounts where is_active=true and is_postable=true من القراءة الخاصة بالميزة، لربط ERP09؛ gl_account_id nullable بحسب schema، اعرض تحذير عدم الجاهزية عند null ولا تنشئ قاعدة محاسبية أخرى. ERP20/ERP09 مترجمان من Core، ERP10 عند عدم تطابق العملة، 23505 عند تكرار المصدر. 
لا فتح/ترحيل/تعديل/صفر اصطناعي للحركات. الحساب الجديد يظهر صفر **عندما يعيده الخادم**. ربط مصدر الحساب مع B يتم من جداول الـbackend وroute، لا استيراد feature. لا روابط للسندات/الرصيد الافتتاحي حتى routes موجودة في vscode. كتابة finance.manage وbranch operate إذا غير null، ولا fallback صلاحية أخرى.

## الصلاحيات وحدود الأمان
get_my_access هو المصدر؛ فشل التحميل يمنع القراءة/الكتابة. RLS والسياسات الخادمية المرجع. لا حسابات أو بيانات وهمية. التعديل scoped بالمعرف والفرع/الأصل؛ لا كتابة financial_transactions أو balances أو journal. لا تغيير migration.

## تخطيط وحالات
ويب متصل؛ CrudListScreen + CrudDataSection بترقيم 25 افتراضي/10,25,50,100، وAppFormDialog للنماذج الصغيرة، AppEntityPicker للقراءات المستقلة. البحث debounce 300ms، PostgrestValue.escapeLike، آخر طلب يفوز، SortCriteria مع id tie-break، فلتر الحالة في الخادم. لا تصفية/فرز محلي لصفحة جزئية. Loading/Empty/No Results/Error/Permission Denied/readOnly، تأكيد التعطيل، قفل الحفظ أثناء الطلب. أرقام غربية، context.ui، AppKey ar/en، 360/600/900/1200 × RTL/LTR × Light/Dark حالات اختبار منفصلة. 

## التحقق والقرارات المفتوحة
اختبارات النموذج والـRepository وعزل الفرع ومصدر العملة، Cubit طلب أحدث وصلاحية كل فعل، UI matrix، CI على SHA. JWT، الأدوار السبعة، ERP16، RLS، المصدر والعملة وGL والتعطيل، S37-AC1 مع B. لا تطبيق migrations ولا تحقق REST/JWT. روابط B معلقة حتى وجود files routes في vscode. لا ادعاء تنفيذ.
