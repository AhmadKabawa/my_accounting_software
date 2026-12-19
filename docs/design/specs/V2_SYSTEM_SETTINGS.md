# V2 System Settings — S78 (A1)

الهدف: قراءة الإعدادات الخمسة المعروفة من settings، مع نطاق GLOBAL/BRANCH/USER وأثر المفتاح. /settings/system، ويب متجاوب. المصدر S78 وI-01/I-02 وDATA_MODEL. لا تغيير DISCOUNT_MAX_PERCENT في هذه المرحلة. صلاحية القراءة حسب RLS، والكتابة settings.manage. عند تعذر صلاحية الوصول أو الشبكة اعرض الحالة ولا تفترض قيم الخادم. القيم الحالية الموثقة ليست بديلاً عن قراءة القاعدة.

NEGATIVE_STOCK_POLICY وCOST_METHOD وTIMEZONE: البدائل المسموحة غير موثقة؛ عرض فقط حتى تثبيت العقد. REQUIRE_COST_ON_SALE: N/Y، لا Y حتى اكتمال opening_readiness() بعقد مثبت؛ تعطيل N مع تأكيد. جميع التغييرات الحساسة بتأكيد. لا نص حر.

عرض بطاقات بقيمة ونطاق، عبر AppPageTemplate/AppBadge والتوكنز؛ RTL/LTR والثيم مع Core. حالات Loading/Empty/Error/Permission Denied/readOnly؛ حظر الإرسال المكرر. اختبارات mapping/repository والفشل؛ REST/JWT/RLS والأدوار السبعة والقبول البصري غير مثبتة. لا SQL ولا migrations.
