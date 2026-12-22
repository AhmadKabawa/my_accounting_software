# عقد الطباعة — نموذج البيانات وAPI (2026-12-17)

## تغييرات فرع إغلاق الطباعة

- ملفات المهاجرة 28 ثم 29 قيد المراجعة. الأولى تعالج حالة السعر ذي المبلغ الفارغ، والثانية تضيف وسيط الفرع وتفويض القوائم. لم تُطبّق على قاعدة.
- يرسل العميل الفرع عند طلب الأسعار. عند خطأ توقيع RPC غير الموجود فقط يعيد الطلب بالتوقيع السابق. رفض الصلاحية لا يؤدي إلى إعادة الطلب.
- الطباعة التسلسلية تتحقق من عرض الصفحة قبل الإرسال وتستخدم تغذية بالملليمتر بعد كل صفحة. الدور يحدد إعدادات الجهاز المحلية. اختيار Web Serial يتطلب إجراءً من المستخدم عند تعدد المنافذ؛ يتطابق المعرف USB عند تحديده.
- تستخدم طابعات TSPL وZPL تعريف النظام وحوار الطباعة. مسار ESC/POS لا يرسل أوامر تلك اللغات.

## 23. قوالب الطباعة وبيانات الطباعة — 2026-12-17

المصدر: فحص مباشر لمشروع Supabase `test vaude store with claude` (`mgtkjmkaydqrugvhplci`) بعد migrations الطباعة الخمس. تفاصيل عقد Flutter واختبارات القبول في [PRINT_TEMPLATES_BACKEND.md](PRINT_TEMPLATES_BACKEND.md).

### 23.1 سجل migrations

| version | migration | الأثر |
|---|---|---|
| `20261217025859` | `print_templates_table` | جدول القوالب، القيود والفهارس وRLS والتدقيق |
| `20261217025913` | `print_templates_permission_and_error_codes` | `print.templates.manage` (id 47) وERP31/ERP32 |
| `20261217025938` | `save_print_template_rpc` | الحفظ الجزئي والتزامن المتفائل والتحقق من القالب |
| `20261217030034` | `get_product_print_data_rpc` | جلب بيانات المتغيرات والأسعار دفعة واحدة |
| `20261217030121` | `print_assets_storage_bucket` | bucket الصور `print-assets` وسياسات التخزين |

### 23.2 جدول `public.print_templates`

- `id` هو المفتاح الأساسي identity؛ كما توجد `uuid` و`origin_node_id` و`created_at` و`updated_at` و`updated_by`.
- حقول القالب: `name`, `kind`, `printer_role`, `width_mm`, `height_mm`, `schema_version`, `definition`, `is_default`, `is_active`.
- الأنواع: `label`, `price_tag`, `sheet`. أدوار الطابعة: `label`, `receipt`, `document`.
- فهارس فريدة للاسم (غير حساس لحالة الأحرف)، وUUID، وقالب افتراضي واحد لكل نوع؛ مع فهرس للنوع/التفعيل.
- RLS مفعّل؛ `authenticated` يقرأ، ولا يملك أدوار API صلاحيات DML مباشرة. الحفظ يمر عبر RPC. لا يوجد حذف فعلي؛ التعطيل عبر `is_active=false`.
- سجل التدقيق يلتقط عمليات الجدول وفق آلية `audit_logs` المعتمدة في المشروع.

### 23.3 الدوال

- `public.save_print_template(bigint, timestamptz, jsonb)`: SECURITY DEFINER مع `search_path='' `، وتتطلب `print.templates.manage`. راجع عقد الحفظ والتحقق والتعارض في المستند المرافق.
- `public.get_product_print_data(bigint[], bigint[], bigint[], timestamptz)`: SECURITY DEFINER مع `search_path='' `. يشترط جلسة مصادقة (أو service context). عند طلب الأسعار يشترط `catalog.manage` أو `pricing.manage`، ويستخدم `resolve_price_detail` للتحويل والتقريب. لا يعيد التكلفة.
- `public.resolve_price_detail(bigint, bigint, bigint, timestamptz)` مستخدمة داخلياً لتسوية السعر والتحويل.

### 23.4 Storage والصلاحيات والأخطاء

- `print-assets`: عام للقراءة، حد الملف 2 MiB، MIME: `image/png`, `image/jpeg`, `image/webp`. لا SVG. الكتابة/التعديل/الحذف تتطلب `print.templates.manage`.
- `print.templates.manage` معرف الصلاحية 47. رموز الأخطاء: ERP31 = تعارض نسخة القالب، ERP32 = بيانات/تعريف قالب غير صالح.
- لم تُنشأ بيانات قوالب أثناء اختبارات القبول؛ عدد صفوف الجدول عند المطابقة صفر.

### 23.5 حدود التحقق

اختبارات SQL المبلغ عنها نُفذت داخل معاملة/كتلة تراجعت في النهاية. تأكدت مباشرة من وجود migrations الخمس، والجدول والدالتين والصلاحية ورمزي الخطأ والـ bucket، ومن بقاء الجدول فارغاً. اختبارات HTTP/PostgREST الفعلية ومصفوفة أدوار JWT ليست ضمن إثبات هذا التوثيق. حالات `missing` و`rate_missing` موثقة من عقد الدالة؛ لم تتوفر بيانات حية لاختبارهما بحسب تقرير الاختبار.

## قوالب الطباعة — عقد Flutter (2026-12-17)

التفاصيل الكاملة، حدود الأمان، migrations، وحالة الاختبارات: [PRINT_TEMPLATES_BACKEND.md](PRINT_TEMPLATES_BACKEND.md). هذا القسم هو ملخص نقاط التكامل العملية.

### الصلاحية والأخطاء

- أضف `print.templates.manage` إلى `KnownPermissionCodes` في Flutter؛ معرفها في القاعدة 47. تُمنح لمدير النظام وفق إعداد الصلاحيات.
- أضف `ERP31` إلى مفاتيح أخطاء تعارض النسخة (`ErpErrorKeys` أو `ServerErrorKeys`) و`ERP32` إلى مفاتيح قالب غير صالح.
- القراءة من `print_templates` متاحة للمستخدم المسجل؛ لا تنفذ INSERT/UPDATE/DELETE مباشرة. اكتب حصراً عبر RPC.

### حفظ القالب

- endpoint: `POST /rest/v1/rpc/save_print_template`.
- body: `p_template_id` (null للإنشاء)، `p_expected_updated_at` (null للإنشاء، وقيمة `updated_at` التي قرأها Flutter عند التعديل)، و`p_payload` كائن JSON جزئي.
- الحقول المعروفة: `name, kind, printer_role, width_mm, height_mm, schema_version, definition, is_default, is_active`. التعديل جزئي؛ الحقول غير المرسلة تبقى كما هي.
- `kind` في قاعدة البيانات هو `price_tag` وليس `priceTag`. لا تخلط بين `schema_version` ونسخة codec داخل `definition`.
- `definition` كائن JSON حتى 256 KiB؛ قاعدة البيانات تتحقق من نوعه وحجمه وتمنع HTML/السكربت، لكنها لا تفرض أسماء مفاتيح codec. مخطط Flutter/codec هو مرجع بنية عناصر القالب.
- ERP31: تعارض optimistic concurrency؛ أعد تحميل القالب واعرض التغييرات قبل إعادة المحاولة. ERP32: بيانات أو نوع أو قياسات أو تعريف غير صالح.
- لا يوجد delete RPC/حذف فعلي؛ استخدم `is_active=false`. قالب واحد افتراضي لكل `kind`؛ تعيين افتراضي جديد يزيل الصفة عن السابق.

### بيانات الطباعة

- endpoint: `POST /rest/v1/rpc/get_product_print_data`.
- body: `p_variant_ids: bigint[]`, `p_price_list_ids: bigint[]` (اختياري)، `p_currency_ids: bigint[]` (اختياري)، `p_at: timestamptz` (اختياري؛ الافتراضي الآن).
- الحدود: 500 متغير، 5 قوائم أسعار، 4 عملات. تكرار المعرفات يزال؛ المعرفات غير الموجودة تظهر في `missing_variant_ids`.
- يعيد بيانات المنتج/المتغير واللون المركب ومكوناته والمقاس والخامات والأقمشة وتعليمات العناية والباركود النشط والأسعار. لا يعيد التكلفة مطلقاً.
- الأسعار الأصلية والمحولة تسوى في الخادم عبر `resolve_price_detail`؛ القيمة المحولة تحمل `approximate: true`. السعر غير الموجود يعاد كحالة `missing`، ونقص سعر الصرف كـ`rate_missing`، دون إسقاط الاستجابة كلها.
- **حد أمني مهم:** عند طلب الأسعار تتطلب الدالة `catalog.manage` أو `pricing.manage` وتتحقق من أن القوائم فعالة، لكنها لا تطبق `get_allowed_price_lists` أو نطاق قوائم المستخدم. لذلك لا تعرض هذا RPC كآلية تفويض لقائمة أسعار بعينها؛ أي مستخدم يحمل إحدى الصلاحيتين يستطيع طلب أي قائمة فعالة بمعرفها. يلزم تضييق هذا النطاق في backend قبل الاعتماد على قوائم الأسعار المخصصة للمستخدم.

### صور القوالب

- ارفع الصور إلى bucket `print-assets`. القراءة عامة؛ الرفع والتعديل والحذف يتطلب `print.templates.manage`.
- الحد 2 MiB، والصيغ PNG/JPEG/WebP فقط؛ لا ترفع SVG. استخدم المسارات/الأسماء التي يعتمدها codec أو سياسة التطبيق، ولا تفترض أن bucket يحدد أسماء عناصر `definition`.

### حالة الاختبار

اختبارات SQL المذكورة في تقرير التنفيذ تمت داخل كتلة rollback، والجدول بقي فارغاً. المطابقة المباشرة للقاعدة أثبتت وجود الجدول وRPCs والصلاحية والأخطاء والـbucket. حالات السعر الناقص وسعر الصرف الناقص لم تتوفر في بيانات الاختبار الحية، واختبار PostgREST/JWT الفعلي غير مثبت هنا.
