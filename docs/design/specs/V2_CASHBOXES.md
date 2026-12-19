# V2 — الصناديق وعملاتها (S05/S37)

## 1. معلومات الشاشة والهدف
finance/cashboxes، المسار /finance/cashboxes. تجهيز مورد مالي فعّال لمنظومة إدخال البضاعة، بدون تشغيل مسار البيع والمصروفات. توثيق 2026-12-19 قبل البناء.

## 2. المراجع والبيانات والسيناريوهات والإجراءات
DATA_MODEL snapshot 2026-12-02، SUPABASE_API_INTEGRATION، S05/S37، I-04/I-06/I-08/I-09/I-15، GET_MY_ACCESS، CORE_MAP، FEATURE_CHECKLIST.

قائمة الصناديق بالفرع والاسم والرمز، ثم عملاتها تحت كل صندوق. create: branch_id مطلوب من الفروع الفعالة المسموحة للعمل، name مطلوب <=100، code مطلوب <=50 unique؛ edit الاسم والرمز، الفرع ثابت بعد إنشاء الصندوق لتجنب نقل حسابات وحركات قائمة بلا إجراء خلفي. التعطيل بدل الحذف. cashbox_accounts: currency_id من العملات الفعالة وغير مكررة لهذا الصندوق؛ toggle is_active يعيد استخدام السجل، لا DELETE ولا إعادة إنشائه عند التعطيل. الصلاحيات: finance.manage أو pos.manage مع operate على فرع الأصل؛ القراءة عبر سياسات cashboxes ووجود الأب. لا إنشاء نقاط بيع/ربط أجهزة/كاشير أو جلسات؛ خارج المسار. العملات والحسابات المملوكة لاحقاً للميزات الأخرى تقرأ من REST الخاص بهذه الميزة فقط.

## الصلاحيات وحدود الأمان
get_my_access هو المصدر؛ فشل التحميل يمنع القراءة/الكتابة. RLS والسياسات الخادمية المرجع. لا حسابات أو بيانات وهمية. التعديل scoped بالمعرف والفرع/الأصل؛ لا كتابة financial_transactions أو balances أو journal. لا تغيير migration.

## تخطيط وحالات
ويب متصل؛ CrudListScreen + CrudDataSection بترقيم 25 افتراضي/10,25,50,100، وAppFormDialog للنماذج الصغيرة، AppEntityPicker للقراءات المستقلة. البحث debounce 300ms، PostgrestValue.escapeLike، آخر طلب يفوز، SortCriteria مع id tie-break، فلتر الحالة في الخادم. لا تصفية/فرز محلي لصفحة جزئية. Loading/Empty/No Results/Error/Permission Denied/readOnly، تأكيد التعطيل، قفل الحفظ أثناء الطلب. أرقام غربية، context.ui، AppKey ar/en، 360/600/900/1200 × RTL/LTR × Light/Dark حالات اختبار منفصلة. 

## التحقق والقرارات المفتوحة
اختبارات النموذج والـRepository وعزل الفرع ومصدر العملة، Cubit طلب أحدث وصلاحية كل فعل، UI matrix، CI على SHA. JWT، الأدوار السبعة، ERP16، RLS، المصدر والعملة وGL والتعطيل، S37-AC1 مع B. لا تطبيق migrations ولا تحقق REST/JWT. روابط B معلقة حتى وجود files routes في vscode. لا ادعاء تنفيذ.
