# A1 — تغطية حقول إعدادات النظام

**Feature:** `system_settings` / ADM-06  
**مصدر البيانات:** `docs/backend/DATA_MODEL.md` §7 و§8، وS78 في `docs/product/scenarios/02_structure_settings.md`.  
**مرجع الجدول:** `public.settings`؛ لا migrations أو تعديل قاعدة في هذه المرحلة.

| الحقل | النوع/القيد | إلزامي | الافتراضي/القيمة الموثقة | إنشاء | تعديل | قائمة/عرض | بحث/فلترة/ترتيب | قرار العرض |
|---|---|---:|---|---|---|---|---|---|
| id | bigint PK | نعم من القاعدة | تولده القاعدة | لا | لا | لا | لا | هوية تقنية فقط |
| scope_type | varchar(10), GLOBAL/BRANCH/USER | نعم | GLOBAL | نعم | نعم | شارة نطاق | فلتر نطاق | اختيار نطاق مضبوط |
| branch_id | bigint FK branches | عند BRANCH | null لغير BRANCH | حسب النطاق | حسب النطاق | اسم الفرع | فلتر الفرع | مطلوب فقط مع BRANCH |
| user_id | uuid FK users | عند USER | null لغير USER | حسب النطاق | حسب النطاق | المستخدم | فلتر المستخدم | مطلوب فقط مع USER |
| setting_key | varchar(80) | نعم | مفاتيح مسجلة فقط | لا | لا | اسم ووصف المفتاح | فلتر المفتاح | لا إدخال حر ولا إنشاء مفتاح من الواجهة |
| value_text | varchar(500) | نعم | القيم الحالية موثقة أدناه | نعم | نعم | قيمة مع وصف الأثر | لا | محرر مقيد؛ لا نص حر |
| updated_by | uuid FK users | لا من الواجهة | trigger | لا | لا | لا | لا | تديره القاعدة |
| updated_at | timestamp قياسي | لا من الواجهة | trigger | لا | لا | وقت آخر تحديث | ترتيب اختياري | للعرض فقط |

## مفاتيح الإعدادات الموثقة

| المفتاح | القيمة الحالية الموثقة | العرض والتحرير |
|---|---|---|
| NEGATIVE_STOCK_POLICY | BLOCK | عرض القيمة الموثقة فقط؛ لا تُخترع قيم بديلة غير موثقة في DATA_MODEL |
| COST_METHOD | LAST | عرض القيمة الموثقة فقط؛ الوثيقة تنص أنه أساس تسعير افتراضي فقط، والربح من المتوسط |
| REQUIRE_COST_ON_SALE | N | خيار مضبوط N/Y فقط؛ لا يسمح بالانتقال إلى Y قبل اكتمال `opening_readiness()`، وإلا يبقى معطلاً مع سبب واضح |
| DISCOUNT_MAX_PERCENT | 10 | عرض فقط؛ تغيير السقف يتم عبر مسار `set_discount_cap` وليس تحرير صف الإعدادات |
| TIMEZONE | Asia/Damascus | عرض القيمة الموثقة فقط؛ لا قائمة مناطق زمنية معتمدة موثقة، لذلك لا يُفتح محرر حر |

## النطاق والأولوية

- النطاقات: GLOBAL وBRANCH وUSER، مع شارة وصف وأثر لكل مفتاح.
- أولوية القراءة الفعلية: USER ثم BRANCH ثم GLOBAL عبر `erp.get_setting(key, branch, user)`.
- القيود: GLOBAL يتطلب branch_id/user_id فارغين؛ BRANCH يتطلب branch_id فقط؛ USER يتطلب user_id فقط.
- القراءة: GLOBAL للجميع، BRANCH للفروع التي يستطيع المستخدم رؤيتها، USER لصاحب الإعداد؛ `settings.manage` يتيح إدارة أوسع.
- الكتابة: `settings.manage`، مع استثناء RLS لمالك إعداد USER كما هو موثق؛ الواجهة الإدارية نفسها تتطلب `settings.manage`.

## نقاط غير موثقة — لا تخمين

- لم يوثق DATA_MODEL مجموعة القيم المسموحة لـ NEGATIVE_STOCK_POLICY وCOST_METHOD ولا قائمة TIMEZONE؛ لذلك لا تُنشأ خيارات إضافية.
- لم يوثق DATA_MODEL شكل JSON الراجع من `opening_readiness()`. يظل شرط تفعيل REQUIRE_COST_ON_SALE fail-closed إلى أن يتوفر عقد رد موثق ومختبر؛ لا نستنتج الجاهزية من JSON غير مفهوم أو من بيانات جزئية.
