# A1 — أثر التكامل لإعدادات النظام

**Feature:** `system_settings` / ADM-06  
**المراجع:** S78، `DATA_MODEL.md` §7/§8/§10.1، `GET_MY_ACCESS.md`، و`SUPABASE_API_INTEGRATION.md`.

1. **الكيانات المرتبطة:** `settings` مع `branches` و`users`; مفاتيح الإعدادات الخمسة ثابتة في العميل وليست صفوف قاموس قابلة للإنشاء.
2. **إنشاء/اختيار الكيان:** اختيار الفرع/المستخدم من بيانات مرئية فقط؛ لا إنشاء فرع أو مستخدم من هذه الشاشة.
3. **التنقل:** ADM-06 صفحة إعدادات محمية؛ لا تعتمد على إخفاء الرابط وحده، والحارس يقرأ لقطة `get_my_access()`.
4. **Core:** إعادة استخدام IApiClient/AppEndpoint وAccessCubit وAppText/AppButton وAppFormDialog والـtokens؛ لا إنشاء Dio أو نظام صلاحيات أو نظام تصميم جديد.
5. **الصلاحيات/RLS:** تتطلب الشاشة `settings.manage`; القراءة والنطاقات تظل محكومة بسياسات الجدول. فشل access snapshot يعني منع الإدارة. RLS هو الحماية الفعلية.
6. **التحقق/التفرّد:** احترام `ck_settings_scope_cols` والفهارس الجزئية الفريدة لكل scope/key. لا إرسال branch_id مع USER/GLOBAL ولا user_id مع BRANCH/GLOBAL.
7. **البحث/الفلترة/الترتيب:** الفلاتر على الخادم عند قراءة صفوف settings؛ مجموعة المفاتيح الصغيرة المعروفة محلياً ليست بيانات قابلة للبحث الحر. لا تجميع محلي لصفحات ناقصة.
8. **دورة الحياة:** لا حذف إعدادات ولا إنشاء مفاتيح جديدة من الواجهة؛ تعديل قيمة ضمن مفتاح معروف ونطاق صحيح. تأثير القيمة يسري عبر آلية `erp.get_setting` ذات أولوية USER ثم BRANCH ثم GLOBAL.
9. **Backend/API/RPC:** REST على `/rest/v1/settings` للقراءة والكتابة بحسب RLS. `opening_readiness()` قراءة RPC مستقلة فقط؛ لا SQL ولا migrations. شكل ردها غير موثق حالياً، لذلك بوابة REQUIRE_COST_ON_SALE=Y تبقى مغلقة fail-closed حتى توثيق العقد والتحقق منه. `DISCOUNT_MAX_PERCENT` عرض فقط لأن تحديثه يتم عبر `set_discount_cap` في مسار البيع.
10. **الاختبارات/المخاطر:** اختبارات DTO والنطاقات وscope constraints وRLS UX، Cubit loading/empty/error/success، readiness unknown/not-ready/ready بعد توثيق العقد، منع التعديل دون settings.manage، تأكيد تغيير المفتاح الحساس، RTL/LTR والثيمين والأحجام. لا migration ولا تغيير backend ضمن A1.

**لا يوجد Integration مطلوب** مع المشتريات أو المخزون أو المدفوعات في A1؛ شاشة الإعدادات تقرأ/تعدّل جدول settings فقط، مع اعتماد readiness على RPC محاسبي للقراءة دون تعديل بيانات B.
