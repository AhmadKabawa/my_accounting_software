# تدقيق الموظفين والرواتب — HR & Payroll UI / Core / Architecture

الفرع: docs/audit-pricing-parties-2026-12-27 | التاريخ: 2026-12-28
قراءة مصدرية L1/L2 لعينة الموظفين ضمن Organization والرواتب ضمن Finance؛ يكمل تقارير القسمين ولا يعيد اعتبار الملاحظات القديمة اكتشافات جديدة.

## نطاق التدفقات
Employees list/editor، ربط person موجود أو إنشاء جديد، تعديل بيانات العمل، Payroll month list، employee detail، salary terms، accrual، pay/advance/apply. فحص عقود REST/RPC المقروءة؛ لا ادعاء بوجود نظام حضور وإجازات أو HR كامل.

## سجل النتائج
| ID | Priority | Finding |
|---|---|---|
| HR-01 | P1 | إنشاء الموظف والشخص غير ذري |
| HR-02 | P1 | تعديل الشخص والعمل غير ذري |
| HR-03 | P1 | هوية retry غير محفوظة خارج محرر الموظف |
| HR-04 | P2 | جلب جميع الأشخاص المؤهلين للربط |
| HR-05 | P2 | نطاق الموظفين بلا فرع يحتاج قراراً |
| PAY-01 | P1 | fallback صامت من RPC المرقّم إلى كامل الشهر |
| PAY-02 | P1 | مفتاح الحركة المالية محلي لعمر الحوار |
| PAY-03 | P1 | التحقق من حدود الدفع والتسوية يحتاج عقد backend |
| PAY-04 | P2 | تكرار منطق الحالة والطلبات في list/detail |
| PAY-05 | P2 | دورة حياة الفرع والشهر والصلاحيات تحتاج اختبارات |
| PAY-06 | P2 | فحص عقد الرواتب والترحيل والعملات غير مكتمل |

## الأدلة والمقترحات ومعايير القبول

### HR-01 — إنشاء ذري
EmployeesRepository.save ينشئ parties ثم employees، وعند فشل الثاني يستعلم byParty ويعوض بحذف الشخص الجديد فقط إذا أمكن التأكد. employee_atomic_create_request.md يقر بأن RPC ذري pending. هذا دين تقني موثق، وليس اكتشافاً جديداً.
المقترح: RPC authenticated بمعاملة واحدة ومفتاح idempotency scoped، والتحقق من أهلية الشخص والفرع والصلاحيات.
القبول: فشل insert لا يترك person يتيم؛ retry يعيد نفس IDs؛ رفض cross-branch؛ لا حذف لشخص سابق.

### HR-02 — تعديل ذري
_edit يحدث party ثم employee، ويعيد party عند فشل الثاني إذا authorized. إذا سُحبت الصلاحية بعد تحديث الشخص يرجع PermissionFailure قبل كتابة الموظف دون تعويض. optimistic updated_at موجود لكل طلب، لكنه لا يضمن ذرية العملية.
المقترح: RPC تعديل ذري مع version لكلا السجلين، ونتيجة conflict واضحة.
القبول: سحب صلاحية أو تعارض أو فشل الطلب الثاني لا يترك تعديل جزئي غير معلن؛ اختبار timeout بعد commit.

### HR-03 — استعادة المحاولة
EmployeeEditor يحتفظ _retainedParty داخل State ويستخدمه في draft.linkPartyId. عند فشل createParty قبل وصول ID لا توجد في المسار المقروء هوية طلب يمكن الاستعلام بها. إغلاق المحرر يفقد المتغير المحلي؛ خطر duplicate عند رد مفقود.
المقترح: اعتماد idempotency من HR-01 مع استعادة العملية عبر request ID آمن، وعدم تخزين بيانات شخصية غير لازمة.
القبول: انقطاع بعد إنشاء person ثم إعادة فتح المحرر لا ينشئ نسخة أخرى؛ عرض حالة pending/confirmed بوضوح.

### HR-04 — lookup
availableParties يجلب كل PERSON active بلا employee بصفحات 100. EmployeeEditor FutureBuilder يحولها إلى خيارات محلية، ويعرض retry عند failure. الحجم غير مقاس.
المقترح: server-side lookup مشترك مع Parties/Core، ترقيم وبحث اسم/هاتف حسب الصلاحية.
القبول: لا تحميل كامل الأشخاص؛ اختيار موجود والتحقق من أهليته عند الحفظ؛ عدم تسريب هاتف غير مصرح.

### HR-05 — الموظف بلا فرع
EmployeesRepository.listParameters يسمح branch_id.is.null مع الفروع المرئية؛ list يرفض إذا branches فارغة. EmployeesCubit.canEdit يسمح row.branch null عند canAdd؛ EmployeeEditor يختار defaultBranch عند تعديل موظف بلا فرع. قد يكون سلوكاً مقصوداً.
المقترح: قرار واضح لملكية الموظف غير المعين، وعرض الفرع الافتراضي دون تغيير صامت.
القبول: أدوار A/B وموظف بلا فرع، نقل صريح ومصرح، اختبار RLS والخصوصية.

### PAY-01 — fallback
PayrollRemote.page يستدعي get_payroll_month_page ثم read/get_payroll عند أي ApiException statusCode 404. PayrollListCubit يستخدم query.pageSnapshot إذا employeeCount null. PayrollEditorCubit يستخدم page مع employee عند التفاصيل. fallback لا يرسل search/status/employee/page إلى read؛ القائمة قد تعوض محلياً، لكن الأداء والعقد مختلفان.
المقترح: capability/version صريح، تمييز RPC غير موجود عن 404 آخر، توثيق نشر العقد قبل إزالة fallback.
القبول: مقارنة النتائج بين المسارين لكل فلتر وترقيم وتفاصيل موظف؛ قياس payload؛ لا fallback صامت لخطأ غير متعلق بالتوافق.

### PAY-02 — idempotency
PayrollActionForm يولد UUID عشوائي ويحفظ _request و_lastPayload محلياً، ويعيد استخدامه عند نفس payload. PayrollRemote.move يرسل p_request. عند إغلاق الحوار أو إعادة تشغيل التطبيق لا تظهر آلية استعادة في الملفات المقروءة؛ خطر تكرار حركة بعد timeout غير محسوم.
المقترح: request lifecycle مشترك مع تدفقات الدفع، حفظ pending metadata آمنة واستعلام نتيجة الطلب قبل تكراره. لا تغيير لعقد RPC قبل فحصه.
القبول: timeout بعد commit ثم إغلاق وإعادة فتح؛ حركة واحدة فقط؛ payload مختلف لا يعيد استخدام المفتاح؛ تحقق server-side من uniqueness.

### PAY-03 — حدود الحركة
PayrollActionForm._submit يتحقق من Money موجب وdue 1..31 وصلاحيات الفرع/pay، ويعيد التحقق عند confirm. منتقي advance يعرض سلف الموظف، و_suggestedAmount يقارن العملة قبل اقتراح قيمة. لا يظهر في الجزء المقروء تحقق شامل من تجاوز remaining أو توافق العملة أو حالة الفترة؛ قد تكون كلها في RPC.
المقترح: مصفوفة pay/advance/apply، قيود واضحة للمستخدم مع تحقق ذري backend؛ لا فرض منع العملات المختلفة إذا العقد يدعم FX.
القبول: دفع زائد، سلفة مستنفدة، عملة مختلفة، فترة مغلقة، حركتان متزامنتان؛ لا ترحيل غير متوازن ولا خطأ صامت.

### PAY-04 — الحالة
PayrollListCubit يخزن data خارج PagedList state ويتحقق state.query == query قبل تحديثها؛ PayrollEditorCubit يملك PayrollState و_load لحماية الرد القديم. كلاهما يستعمل PayrollRemote مباشرة. لا إثبات لسباق فعلي.
المقترح: عقد repository/typed state مشترك للـmetadata والصفوف مع revision؛ إبقاء قائمة وتفاصيل منفصلتين وظيفياً.
القبول: تبديل الشهر/البحث سريعاً ثم رجوع للاستعلام نفسه، لا اختلاط metadata والصفوف؛ اختبار retry وempty/error.

### PAY-05 — سياق الصلاحيات
PayrollPage يستخدم watch<AccessCubit> ومفاتيح snapshot/branch/month/employee لإعادة إنشاء القائمة أو التفاصيل. PayrollActionForm يفحص الصلاحية مرتين عند الحفظ؛ حماية جيدة. أثر تبديل الفرع أثناء حوار أو طلب مالي يحتاج اختباراً.
المقترح: ربط كل pending operation بنطاق ثابت وإظهار الفرع والشهر، وعدم إعادة استعمال بيانات نطاق سابق.
القبول: تبديل الفرع وسحب صلاحية أثناء confirm وطلب جارٍ؛ لا عرض بيانات فرع سابق ولا نجاح مضلل.

### PAY-06 — الأثر المحاسبي
PayrollRemote يرسل save_employee_salary وpost_salary_accrual وpost_payroll_movement، Money.toPlainString وDateOnly. لم تُقرأ SQL migrations أو اختبارات FX/payroll في هذه المهمة. لا يمكن إثبات صحة الترحيل أو حالة نشر migration 55/70 من أسماء الملفات.
المقترح: جرد العقود حسب SHA والبيئة، اختبار accrual المتكرر، pay/advance/apply، أسعار الصرف والتقريب والفترات المغلقة والقيود الناتجة.
القبول: reconciliation بين الراتب المستحق والمدفوع والمتبقي والسلف وGL، واختبارات صلاحيات وأثر محاسبي على clone؛ لا تنفيذ إنتاجي ضمن التدقيق.

## نقاط القوة
EmployeesCubit يستخدم PagedListCubit وsnapshot check؛ فرز server-side مع tie-break؛ updated_at للحماية التفاؤلية؛ تعويض محدود وتحقق من غياب الشخص قبل retry. Payroll يستخدم CrudListScreen وDetailPageTemplate وEntityEditor وCoreEntityPickerField وMoney وDateOnly؛ حماية busy وrevision وrequest UUID. المحافظة عليها عند الإصلاح.

## خطة التنفيذ
HR-01/02/03 وPAY-02/03: سلامة العمليات المالية والهوية؛ PAY-01: عقد النشر والترقيم؛ HR-04/05: lookup والنطاق؛ PAY-04/05/06: الحالة والتكامل والاختبارات. الأولويات مقترحة.

## المصادر
- [Employees repository](../../lib/app/features/org/employees/data/employees_repository.dart)
- [Employees cubit](../../lib/app/features/org/employees/presentation/employees_cubit.dart)
- [Employee editor](../../lib/app/features/org/employees/presentation/employee_editor.dart)
- [Atomic create request](../backend/pending_migrations/employee_atomic_create_request.md)
- [Payroll remote](../../lib/app/features/finance/payroll/data/payroll_remote.dart)
- [Payroll page](../../lib/app/features/finance/payroll/presentation/payroll_page.dart)
- [Payroll list cubit](../../lib/app/features/finance/payroll/presentation/payroll_list_cubit.dart)
- [Payroll editor cubit](../../lib/app/features/finance/payroll/presentation/payroll_cubit.dart)
- [Employee detail](../../lib/app/features/finance/payroll/presentation/payroll_employee_detail.dart)
- [Action form](../../lib/app/features/finance/payroll/presentation/payroll_action_form.dart)

حدود: بعض الملفات قرئت كمقاطع؛ لم تُفحص كل الحقول وrow actions وroute registry وaccess helpers وSQL/RLS والاختبارات. لا تشغيل Flutter أو CI أو backend، ولا قياس أداء. التقرير لا يغير الكود أو قاعدة البيانات.
