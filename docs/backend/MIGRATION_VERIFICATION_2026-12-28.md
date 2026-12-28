# حالة هجرات POS ومرتجعات الشراء — بداية مهمة الإصلاح

نقطة مراجعة المستودع: `main@95bda32444276b50befc8ebddd08215fe89245f8`. هذه حالة الأدلة في المستودع، **وليست فحصاً حياً أو إذناً للتطبيق**. فرع المهمة `fix/development-foundation-audit` لا يكتب إلى Supabase.

| الهجرة | دليل المستودع | الحالة القابلة للإثبات | ما بقي |
|---|---|---|---|
| 61 — purchase return draft + refund link | [SQL](pending_migrations/61_purchase_return_draft.sql)، [rollback](pending_migrations/61_purchase_return_draft_rollback.sql)، [tests](pending_migrations/61_purchase_return_draft_tests.sql)، [backend request](pending_migrations/61_purchase_return_backend_requests.md) | Pending موثق في README وPR #333/#334؛ لا إثبات نشر في هذه المهمة | مراجعة الخصومات والذرية، اختبار disposable DB ثم REST/JWT/RLS بإذن منفصل |
| 72 — POS drawer financial movements | [سجل التطبيق](applied_migrations/2026-12-28/README.md) | **موثق مطبق على مشروع الاختبار** كـ`20261228002912`، واختبار rollback موثق؛ لم نعد فحص القاعدة | تحقق بيئة الهدف وتطابق التعريفات؛ لا إعادة تطبيق تلقائية |
| 74 — POS shift expenses | [SQL](pending_migrations/74_pos_shift_expenses.sql)، [rollback](pending_migrations/74_pos_shift_expenses_rollback.sql)، [tests](pending_migrations/74_pos_shift_expenses_tests.sql) | ملفات Pending؛ تطبيقها الفعلي غير مثبت. تشترط 72. | تحقق read-only من migration ledger وRPCs وحقوق الأدوار؛ اختبار معزول ثم REST/JWT؛ لا تعتبر الكود جاهزًا تشغيلياً |
| 75 — POS shift history | [SQL](pending_migrations/75_pos_shift_history.sql)، [rollback](pending_migrations/75_pos_shift_history_rollback.sql)، [tests](pending_migrations/75_pos_shift_history_tests.sql) | ملفات Pending؛ لا إثبات تطبيق أو HTTP/JWT | التحقق من النطاق والقراءة العمياء للكاشير والأدوار؛ اختبار معزول |

**القرار:** لا تُنفّذ migration أو rollback أو SQL tests على قاعدة حية دون موافقة المالك. أغلق كل بند بدليل البيئة/version ونتيجة SQL وREST/JWT منفصلين. فشل RPC لا يُخفى بتجاوز الصلاحيات أو fallback كتابة مباشرة. راجع [خطة المهمة](../audits/DEVELOPMENT_FOUNDATION_PLAN.md).
