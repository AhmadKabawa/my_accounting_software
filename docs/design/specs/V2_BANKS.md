# V2 — البنوك والحسابات البنكية (S37)

## 1. معلومات الشاشة والهدف
finance/banks، المسار /finance/banks. تجهيز مورد مالي فعّال لمنظومة إدخال البضاعة، بدون تشغيل مسار البيع والمصروفات. توثيق 2026-12-19 قبل البناء.

## 2. المراجع والبيانات والسيناريوهات والإجراءات
DATA_MODEL snapshot 2026-12-02، SUPABASE_API_INTEGRATION، S37، I-04/I-06/I-08/I-09/I-15، GET_MY_ACCESS، CORE_MAP، FEATURE_CHECKLIST.

قائمة البنوك (الاسم والرمز والحالة)، وتوسيع حسابات البنك ضمن سياقه مع ترقيم مستقل. نموذج البنك name مطلوب <=150 وcode nullable <=50؛ unique code؛ تعطيل بدلاً من حذف. نموذج الحساب bank_id من البنك المحدد، branch_id اختياري حسب schema مع منتقي الفروع المسموحة، currency_id إلزامي من العملات الفعالة، account_name إلزامي <=150، account_number اختياري <=100؛ unique(bank_id,account_number) وفق DATA_MODEL وليس قيداً عالمياً. الحسابات بلا فرع ضمن RLS فقط. كتابة البنك finance.manage أو masterdata.manage؛ كتابة الحساب finance.manage وcan_access_branch(operate) عند الفرع غير null؛ قراءة البنوك authenticated، الحسابات الصلاحيات المالية/POS الموثقة + فرع. لا عرض كشف حساب بنكي أو تحويلات، ولا تعديل رصيد؛ تعطيل البنك لا يعطل الحسابات الأخرى ضمنياً. لا تغيير عملة/فرع الحساب البنكي بعد إنشاء الربط المالي إلا بعقد موثق؛ في الوقت الحالي تثبيت مصدر العملة والفرع عند تعديل الحساب الموجود لتفادي الإخلال بتاريخ الحركات. افحص RLS الفعلية عند قبول المالك.

## الصلاحيات وحدود الأمان
get_my_access هو المصدر؛ فشل التحميل يمنع القراءة/الكتابة. RLS والسياسات الخادمية المرجع. لا حسابات أو بيانات وهمية. التعديل scoped بالمعرف والفرع/الأصل؛ لا كتابة financial_transactions أو balances أو journal. لا تغيير migration.

## تخطيط وحالات
ويب متصل؛ CrudListScreen + CrudDataSection بترقيم 25 افتراضي/10,25,50,100، وAppFormDialog للنماذج الصغيرة، AppEntityPicker للقراءات المستقلة. البحث debounce 300ms، PostgrestValue.escapeLike، آخر طلب يفوز، SortCriteria مع id tie-break، فلتر الحالة في الخادم. لا تصفية/فرز محلي لصفحة جزئية. Loading/Empty/No Results/Error/Permission Denied/readOnly، تأكيد التعطيل، قفل الحفظ أثناء الطلب. أرقام غربية، context.ui، AppKey ar/en، 360/600/900/1200 × RTL/LTR × Light/Dark حالات اختبار منفصلة. 

## التحقق والقرارات المفتوحة
اختبارات النموذج والـRepository وعزل الفرع ومصدر العملة، Cubit طلب أحدث وصلاحية كل فعل، UI matrix، CI على SHA. JWT، الأدوار السبعة، ERP16، RLS، المصدر والعملة وGL والتعطيل، S37-AC1 مع B. لا تطبيق migrations ولا تحقق REST/JWT. روابط B معلقة حتى وجود files routes في vscode. لا ادعاء تنفيذ.
