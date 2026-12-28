# تدقيق المحاسبة العامة — Accounting UI / Core / Architecture

الفرع: docs/audit-pricing-parties-2026-12-27 | التاريخ: 2026-12-28
المنهج: قراءة مصدرية على الفرع، L1/L2 لعينة دليل الحسابات والربط، لا تشغيل. يكمل الملاحظة الأسبوعية وتقرير Finance.

## نطاق الشاشات
AccountingRoutes.all يحتوي chart وmapping فقط في النسخة المقروءة. البحث أعاد ملفات ledger من الفهرس، لكن fetch لملف ledger_list_cubit.dart على الفرع أعاد 404؛ لا يجوز نقل نتائج فرع آخر. القيود والفترات ودفتر الأستاذ والتقارير المالية خارج التغطية المثبتة. المحررات AccountEditor وMappingEditor، الحالة AccountingCubit، وعقد AccountingRemote/RepositoryImpl ضمن العينة.

## سجل النتائج
| ID | Priority | Finding |
|---|---|---|
| ACC-01 | P1 | إعادة تحميل عند كل AccessState |
| ACC-02 | P1 | تحميل كامل الحسابات والربط والأرصدة وسبعة مسارات قراءة |
| ACC-03 | P1 | نافذة تعارض بين التحقق والكتابة |
| ACC-04 | P1 | تعديل الربط دون مقارنة النسخة الأصلية |
| ACC-05 | P2 | فشل الربط يعطل تحرير الحساب والعكس |
| ACC-06 | P2 | البحث المحلي وتوسيع الشجرة دون virtualization ظاهر |
| ACC-07 | P2 | إعادة محاولة شاملة لكل فشل جزئي |
| ACC-08 | P2 | عقد صلاحيات القراءة ونطاق الأرصدة يحتاج إثباتاً |
| ACC-09 | P2 | فجوة تغطية القيود والفترات ودفتر الأستاذ |

## الأدلة والمقترحات ومعايير القبول

### ACC-01 — تحميل الصلاحيات
AccountingScreen: BlocProvider يبدأ load وBlocListener<AccessCubit> يستدعي load دون listenWhen ظاهر. AccountingCubit يزيد _version ويتجاهل الرد القديم، لكنه لا يلغي الطلب ويصدر Loading. سبق رصد أصل المشكلة أسبوعياً؛ هذه متابعة لا اكتشاف مستقل.
المقترح: مفتاح نطاق وصلاحيات مؤثر، إلغاء أو دمج الطلبات، حفظ حالة الشجرة عند refresh آمن.
القبول: تغير غير مؤثر لا يولد طلباً؛ تغير صلاحية يمسح البيانات غير المصرح بها؛ لا رد قديم يستبدل الجديد.

### ACC-02 — تكلفة التحميل
AccountingRepositoryImpl.load يبدأ accounts/mappings/balances/currency/total/active/postable بالتوازي. AccountingRemote._all يقرأ كل الصفحات بحجم 100 ويشترط exact count. _mutate يعيد load قبل الكتابة وبعد نجاحها. عدد HTTP الفعلي قد يتجاوز سبعة.
المقترح: فصل snapshot اللازم للتحرير عن الأرصدة والإحصاءات، قياس ثم aggregate أو lazy load دون كسر التحقق الهرمي.
القبول: قياس الطلبات والبايتات عند فتح chart/mapping وحفظ حساب؛ تطابق الأعداد والأرصدة مع المرجع.

### ACC-03 — تعارض الحساب
AccountingCubit.save يقارن latest مع original ويطبق AccountTree.validate، لكن AccountingRemote.save PATCH يفلتر id فقط. توجد نافذة TOCTOU بين القراءة والكتابة؛ لا دليل على غياب trigger أو حماية backend.
المقترح: شرط version/updated_at أو RPC ذري للتحقق والكتابة.
القبول: محرران متزامنان؛ الثاني يتلقى conflict واضحاً دون overwrite صامت؛ اختبار تغيير parent/postable أثناء الحفظ.

### ACC-04 — الربط المحاسبي
MappingEditor يمرر AccountMapping الجديد فقط إلى upsert. Cubit يتحقق من branch/posting account/key؛ Remote يستخدم merge-duplicates على mapping_key,branch_id. لا مقارنة original في المسار المقروء. deleteOverride يفلتر gl_account_id أيضاً لكن لا يطلب صفاً معاداً؛ تحقق عدد الصفوف غير ظاهر.
المقترح: optimistic concurrency للربط والتحقق من نتيجة الحذف، واختبار uniqueness للربط العام ذي branch_id null.
القبول: تعارض محررين على global/branch mapping لا يضيع بصمت؛ حذف قديم لا يعرض نجاحاً مضللاً؛ لا ربط بحساب غير قابل للترحيل.

### ACC-05 — اقتران الفشل
AccountingScreen يعطل إضافة الحساب عند accountsFailure أو mappingsFailure؛ _mutate يرفض أي عملية عند أحدهما. قد يكون هذا ضرورياً لحماية الاعتماد المحاسبي، وليس خللاً مثبتاً لكل عملية.
المقترح: مصفوفة dependencies لكل mutation، الإبقاء على fail-closed عند الحاجة، وإظهار سبب المنع المحدد.
القبول: فشل mapping لا يمنع عملية مستقلة إلا بقاعدة موثقة؛ لا تجاوز للتحقق من الحسابات المستخدمة.

### ACC-06 — الشجرة والبحث
ChartSection يبني AccountTree في build، يغير query عبر context.go لكل onChanged، وينشئ widgets لكل visibleRows داخل Column؛ expand يضيف كل ids. لا debounce أو lazy rendering ظاهر في الملف. أثر الأداء وإعادة إنشاء route غير مقاس.
المقترح: debounce للبحث، caching للشجرة، lazy rendering إذا أثبت القياس الحاجة؛ الحفاظ على deep link والهرمية.
القبول: بحث وتوسيع آلاف الحسابات دون تقطع ملحوظ، حفظ query وexpanded عند refresh، RTL واختبار لوحة المفاتيح.

### ACC-07 — retry جزئي
ChartSection يعرض banner وزر cubit.load لكل failure من accounts/mappings/balances/currency. كل retry يعيد كامل snapshot.
المقترح: حالة مستقلة لكل قسم أو زر retry موحد مع توضيح نطاقه؛ لا عرض صفر بدل رصيد مجهول.
القبول: فشل currency/balance يبقي الشجرة متاحة ويعيد فقط البيانات المطلوبة إن أمكن؛ لا إخفاء لخطأ.

### ACC-08 — نطاق الوصول
AccountingRoutes.read يقبل accounting.view/manage أو finance.view/manage. Remote يقرأ gl_accounts/gl_account_mappings/v_account_balances دون فلتر فرع صريح؛ قد يكون النطاق مقصوداً ومحمياً بـRLS. completeMovementScope محصور superAdmin في Cubit.
المقترح: مصفوفة صلاحيات لكل view وmutation، تحقق server-side من الفرع والربط العام، توضيح معنى الأرصدة المجمعة.
القبول: JWT finance-only وaccounting-only وأدوار فروع مختلفة؛ لا تسرب أرصدة أو تعديل غير مسموح. لا ادعاء بثغرة حية.

### ACC-09 — حدود المسارات
الملف routing/accounting_routes.dart يثبت chart/mapping فقط. ملف ledger_list_cubit.dart غير متاح على ref عند القراءة. هذه فجوة جرد لا عيب منتج مثبت.
المقترح: مقارنة refs وتحديد مالك القيود والفترات ودفتر الأستاذ قبل تدقيقها.
القبول: قائمة routes فعلية مع SHA وملفات كل شاشة، أو توثيق أنها غير موجودة في هذا الفرع.

## نقاط القوة
Core EntityEditor وCoreEntityPickerField وAppTabs وAppPageBody؛ AccountingEditorGuard؛ version للحماية من الرد القديم؛ AccountTree.validate؛ حماية خصائص system account في payload؛ Decimal للأرصدة؛ فصل أخطاء snapshot. لا فرض CRUD مسطح على الشجرة.

## خطة التنفيذ
ACC-03/04 و08 للتحقق من سلامة الكتابة؛ ACC-01/02 للقياس؛ ACC-05/07 للفشل الجزئي؛ ACC-06 للشجرة؛ ACC-09 لجرد النسخة.

## المصادر
- [Screen](../../lib/app/features/accounting/presentation/accounting_screen.dart)
- [Cubit](../../lib/app/features/accounting/presentation/accounting_cubit.dart)
- [Chart](../../lib/app/features/accounting/presentation/chart_section.dart)
- [Account editor](../../lib/app/features/accounting/presentation/account_editor.dart)
- [Mapping editor](../../lib/app/features/accounting/presentation/mapping_editor.dart)
- [Remote](../../lib/app/features/accounting/data/accounting_remote.dart)
- [Repository](../../lib/app/features/accounting/data/accounting_repository_impl.dart)
- [Routes](../../lib/app/features/accounting/presentation/routing/accounting_routes.dart)

لم تُقرأ جميع ملفات الشجرة والربط والحراسة أو SQL/RLS والاختبارات. بعض الملفات قرئت كمقاطع. لا تشغيل Flutter/CI أو backend أو قياس أداء. الأولويات مقترحة؛ التقرير لا يغير الكود.
