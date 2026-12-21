# خطة تصحيح التنقل وإعادة تنظيم واجهات ERP

الأساس: `redesign/org-branches-warehouses`، مع الاحتفاظ بتغييرات Org وإصلاح الخطوط المدمج.
المرجع: [خريطة التنقل](../../product/ERP_Screen_Navigation_Map.md) §3.2،
[سلوك القائمة](../../ui/sidebar_behavior.md)، [نوع الشاشة](../../ui/screen_type_decision.md)،
[المحررات](../../ui/editors.md)، [التخطيط](../../ui/layout_rules.md).

## الدفعات (كل دفعة PR مستقل/مسودة من آخر أساس متكامل)

| الدفعة | النطاق | شرط الإغلاق |
|---|---|---|
| 1 — التنقل | الرئيسية بلا وجهات؛ تسع وحدات shell؛ نقل كل وجهات الأطراف والمالية والهيكل والإدارة والطباعة، بما فيها روابط التفاصيل الموجودة؛ إزالة Scaffold المزدوج؛ فلاتر صلاحية القراءة | مطابقة الفروع للقائمة، صلاحيات وروابط قديمة، اختبار responsive واختبار dashboard، CI |
| 2 — المالية | البنوك وحساباتها والصناديق وعملاتها والحسابات المالية؛ تحويل الحالتين المحليتين إلى روابط ID مستقرة وحراسة القراءة، حالات المنع/الخطأ بـCore، المحررات الأربعة ومحرر الحساب المالي عبر EntityEditor؛ فحص الفئات والأسباب وفصل finance_master إلى domain/data/presentation | لا فقدان لسياق/صلاحية الفرع أو العملة؛ حفظ/خطأ/إلغاء/استعادة، روابط مباشرة ورجوع، الاختبارات |
| 3 — الأطراف | قائمة وتفاصيل المورد/الزبون؛ DetailPageTemplate + AppPageSection + AppButtonGroup؛ فصل الأرصدة؛ حقل عرض Core مشترك مع Org عند ثبوت تكراره؛ محررات العنوان والملاحظة والدور/الإضافة؛ حفظ partial failure | كل البيانات الحالية محفوظة؛ اختبار create/edit/partial/retry، صلاحيات الأرصدة وRTL |
| 4 — الهيكل | مراجعة الفرع والمستودع الفرعي والمركزي دون إعادة بناء الموجود؛ فحص حدود/سلوك المحررين؛ العملات وأسعار الصرف، ترحيل المحررات إن بقيت مستقلة؛ تنظيم ملفاتها تحت org بعقود الاعتماد المشتركة | حفظ scope وقيود currency/rate والدقة وتوافق روابط /finance القائمة |
| 5 — الإدارة والطباعة | SystemSettings مع SettingsPageTemplate وأسماء مترجمة وقيم مفهومة، أرقام IDs تستبدل بالأسماء عندما توفر العقد؛ PrintSettings بأقسام وحقول قصيرة وCubit للمنطق وInlineBanner؛ PrintTemplates محرر موحد | لا اختراع effective values أو صلاحيات أو أجهزة؛ حفظ إعدادات كل دور؛ اختبارات طباعة غير فعلية |
| 6 — التسعير والتكلفة | Costs + history + alerts على محرك القراءة، فلاتر العملة والقوائم، AppRowActions، تنسيق Money/Date المشترك؛ نقل API من widget إلى repository/cubit، محرر التكلفة، نقل costs تحت pricing؛ تحقق الاستثناءات | لا تغيير حساب السعر/التكلفة على العميل؛ اختبارات query/permissions/paging/format وretire الاستثناء فقط عند تحقق |
| 7 — المشتريات والتحقق النهائي | مراجعة purchase_invoice_details_screen وpurchase list والفئات والأسباب الباقية؛ قوالب المستند المركب، الحفاظ على عمليات الترحيل؛ تدقيق كل محررات الإضافة/التعديل والميزات والسجل والحراس | CI أخضر فعلياً، اختبار روابط وإلغاء وتنسيق RTL/LTR وشاشات narrow، توثيق أي فجوة backend دون تطبيق migration |

## تنظيم feature-first وتبعياتها

المجلدات الحالية فعلياً: `finance/{banks,cashboxes,categories_reasons,currencies,exchange_rates,financial_accounts,payments,shared}`،
`org`، `parties`، `pricing`، `costs`، `system_settings`، `print_templates`.
يُفصل نقل القائمة/الروابط في الدفعة 1 عن نقل الملفات؛ نقل الملفات يتبع دفعة مالك المجال:

- `finance/banks` و`cashboxes` و`financial_accounts` و`categories_reasons` تحت المالية (موجودة بالفعل).
- `parties` يضم الطرف وملحقاته، لا ميزات مكررة للمورد والزبون.
- `org/currencies` و`org/exchange_rates`: نقل المجلدات من finance ودراسة مستهلكي `finance/shared` أولاً؛ لا نقل عقود Money/amount إلى feature ولا إنشاء dependency عكسي. عند الحاجة ضع عقداً مناسباً مشتركاً وفق قواعد المشروع.
- `administration/system_settings` و`administration/print_templates`: نقل تنظيمياً في الدفعة 5؛ يبقى محرك الطباعة والتوصيل في Core.
- `pricing/costs`: نقل من costs وإصلاح الاستيراد ومسارات الاختبارات وDI وkey registry والوثائق والحراس دون زيادة ديون feature_imports.
- لا نقل للمشتريات والكتالوج أو تغيير طبقاتها لمجرد توحيد عنوان القائمة.
- كل عملية نقل تفحص الاستيراد المباشر والنسبي، exports/part، DI، routes، localization، tests، وأي hardcoded paths في الحراس؛ لا aliases/نسخ موازية غير لازمة.

## Screen Design Brief — الدفعة 1 (ترحيل إطار التنقل فقط)

- Home (/home) — report/dashboard: لا مؤشرات بدون عقد بيانات؛ DashboardTemplate + AppEmptyState؛ لا تنقل/CRUD/filters/export/period/stats مدّعاة. تُزال البطاقات السبع الإنتاجية، ولا تُزال القدرة العامة على بطاقات المؤشرات.
- Org (/org/branches و/:id و/:id/warehouses و/org/warehouses/central) — CRUD/detail/CRUD حسب التنفيذ الحالي؛ لا تغيير حقول Branch/Warehouse أو CRUD capabilities أو access أو المحررات. `OrgAccess.canListBranches` يتيح العرض مع viewable branches أو org.manage/central. المسار الاستثنائي فقط عند عدم توفر أي فرع يبقى لإتاحة bootstrap المسموح.
- Finance (/finance/accounts, /finance/banks, /finance/cashboxes, /finance/categories-reasons) وOrg currencies/FX (/finance/currencies, /finance/exchange-rates) — قوائم CRUD؛ إبقاء query, drafts, scopes, status, existing add/edit/actions, readonly rules and error states؛ تفكيك sublist والمؤشرات/المرشحات/محرراتها ليس ضمن هذا التغيير. البنوك والفئات والأسعار المتاحة للقراءة وفق عقود الشاشات القائمة.
- Parties (/parties/customers, /parties/suppliers, new, :id) — CRUD/details/forms; الحقول وعقود PartyKind/Draft/Role والصلاحيات والحفظ الجزئي كما هي. الحفاظ على FormPageTemplate وCrudListScreen إلى دفعة 3؛ إزالة الإطار المكرر فقط.
- Administration (/settings/system, /settings/printing, /settings/printing/templates) — settings/settings/CRUD؛ الحفاظ على حقول device/role/transport/calibration وسياسات SystemSetting والقوالب؛ إعدادات الطباعة محلية وقوالبها تتطلب print.templates.manage. إزالة الإطار المكرر وأزرار الخروج للرئيسية/إغلاق الصفحة؛ لا تغييرات لعمليات الحفظ.
- Purchasing وpricing وcatalog وprofile — لا تعديل لعقود الشاشات؛ الاحتفاظ بحارس مشاهدة فواتير الشراء. لا إضافة شاشات مستقبلية غير منفذة.

**اختيارات قابلة للعكس:** ترتيب القائمة كما طُلب؛ مسارات URL وأسماء routes لا تتغير حتى بعد نقل الملفات. Overview المالية للبنوك (قراءة مستخدم موثّق)، الهيكل للعملات (قراءة قائمة موجودة)، الأطراف للزبائن، الإدارة لإعدادات النظام؛ لا شاشة Hub وهمية. الصلاحيات الحالية للقراءة محفوظة (وليست صلاحيات إدارة مفروضة حديثاً).

## نتائج فحص Org بالقراءة

- OrgScreen يستخدم CrudListScreen؛ BranchDetailsPage يستخدم DetailPageTemplate.
- BranchWarehousesPage وCentralWarehousesPage يستخدمان CrudListScreen؛ قائمة الفرع تحافظ على canWrite(scope).
- BranchEditor وWarehouseEditor يستخدمان EntityEditor وFormSection/FormFieldRow؛ لا ترحيل ثانٍ. نراجع اختبارات السلوك في الدفعة 4.
- لا تغيير في Supabase أو RLS أو البيانات.

## التحقق

البيئة الحالية لا توفر Flutter/Dart أو checkout جاهزاً؛ اتصال GitHub يسمح بقراءة الشجرة ودفع commit وفتح PR. يجب ربط نتائج CI بالـ SHA الفعلي، وعدم اعتبار قراءة المصدر اختبار تشغيل. لا إغلاق لأي دفعة قبل تحقق المخرجات الفعلية، أو توثيق التعذر. كل دفعة تضيف regression tests للحالات المتأثرة؛ التحقق البصري اليدوي للويب والهاتف وويندوز عند توفر تشغيل فعلي.
