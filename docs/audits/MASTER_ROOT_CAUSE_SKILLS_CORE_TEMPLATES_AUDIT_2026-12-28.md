# التجميع المركزي للأسباب الجذرية — مسودة قرار
التاريخ 2026-12-28 | الفرع docs/audit-pricing-parties-2026-12-27
هذا تجميع للتقارير السابقة ومراجعة عينة من القواعد الفعلية، وليس اعتماداً لتغييرها أو إعادة تدقيق كل بند. المسؤولية هنا للطبقة والعقد لا للأشخاص.

## ما ثبت من القواعد الحالية
- AGENTS.md يفرض Preflight وBrief واختيار وصفة وقراءة Core وعدم بناء بديل. الحاكمية: الحراس ثم AGENTS ثم docs/ui ثم Skills. لا تغيير صامت.
- screen_standard.md يفرض البحث قبل paging، ترتيب ثابت، counts خادمية، عملة صريحة، حالات العرض، واختبار 360/600/900/1200 بالاتجاهين والثيمين.
- entity_picker.md يوفر fromSource وEntityPickerSource ويدرس local bounded مقابل remote paged. إذن لا يصح الادعاء أن Core picker غير موجود.
- screen_study_rules.md يحدد FilterBar والمنتقي والفلاتر والإحصاءات والنسخ والمسار. بعض الفجوات مسجلة أصلاً في core_gaps.md.
- build-screen يفرض P0..P7 وcore-change والتحقق وui-review وpre-pr-review؛ لكنه لا يستدعي layout-architect وux-review وui-ux-pro-max صراحة لكل مسار. screen-builder مختصر ويحيل للوصفة؛ الاختصار وحده ليس عيباً.
- flutter-ci.yml يشغل analyze والاختبارات، ولا يظهر dart format في workflow المقروء. لا استنتاج عن جميع workflows.
- القاعدة الحالية لملفات الإرشاد الجديدة أقل من 150 سطراً؛ تقسيم هذه الحزمة بحسب المسؤولية.

## مصفوفة الأسباب
الرموز: R قاعدة، S مهارة، T قالب، C Core، I تنفيذ، B backend، Q تحقق. «مرجح» يحتاج فحصاً إضافياً، «مؤكد» يخص الدليل المحدد فقط.
| ID | التجميع / أدلة من التقارير | السبب الأولي / الثانوي | التصحيح المركزي |
|---|---|---|---|
| RC01 | تحميل الكتالوج والأشخاص INV-01/05 HR-04 W-05 | I/B؛ عقد picker موجود، مدى إلزام remote يحتاج توضيح R | استخدام source الموجود؛ سياسة bounded موثقة، RPC lookup عند الحاجة |
| RC02 | البحث بعد paging POS-02 | I/R؛ معيار البحث قبل paging موجود، favorites يحتاج عقداً خاصاً | فلترة قبل paging واختبار عنصر خارج الصفحة |
| RC03 | تكرار العد INV-02/10 ACC-02 POS-05 | C/I/B مرجح | query scope موحد وaggregate عند ثبوت الكلفة |
| RC04 | access reload ACC-01 INV-11 PAY-05 | I/C؛ قواعد نطاق موجودة، عقد refresh يحتاج تدقيقاً | effective scope key، cancellation/revision |
| RC05 | ومضات التحميل W-02 POS-07 | C/T مرجح | حالات initial/refresh/stale/partial مع ثبات التخطيط |
| RC06 | شجرة وفلاتر محلية W-03 ACC-06 | I/T/C؛ hierarchy استثناء مشروع من CRUD | reuse FilterBar/ListStatsBar، دراسة tree contract |
| RC07 | حراسة المحررات INV-06 POS-08 | T/I مرجح | مراجعة EntityEditor/UnsavedChangesGuard قبل إضافة API |
| RC08 | حفظ جزئي HR-01/02 INV-07 | B؛ ذرية employee creation مطبقة SQL؛ edit وREST/JWT مفتوحة، reorder partial قد يكون مقصوداً | عقد atomic أو partial معلن لكل عملية |
| RC09 | طلب مالي غير محسوم PAY-02 POS-10 HR-03 | B/C/T | lifecycle دائم ومصالحة request ID، منع retry الأعمى |
| RC10 | تعارض الكتابة ACC-03/04 | B/I/R مرجح | version شرطية أو RPC ذري، conflict واضح |
| RC11 | نطاق RLS INV-03 ACC-08 HR-05 PAY-03 | B/R/Q؛ INV-03 موثق، الباقي يحتاج إثباتاً | مصفوفة JWT/branch/action واختبار مباشر |
| RC12 | نشر غير مثبت INV-04 W-01 PAY-01 | B/Q/S | readiness manifest حسب البيئة وSHA؛ لا اعتبار merge نشراً |
| RC13 | فشل جزئي INV-09 ACC-05/07 POS-03 | T/C/I | error boundary بحسب dependency، retry محدد |
| RC14 | سياق async POS-01/04 PAY-04 | I/C | state revision وatomic context transition |
| RC15 | RPC مباشر POS-06 PAY-04 | I/R مرجح | typed repository حيث يثبت احتياج الفصل، لا طبقة شكلية |
| RC16 | جودة التصميم S-01..06 W-06 | S/Q/R؛ بعض المعايير موجودة | أمثلة قابلة للاختبار، مراجعة تصميم، format gate |
| RC17 | حدود التغطية ACC-09 POS-09 PAY-06 | Q/Documentation | registry مطابق للفرع واختبارات تكامل |
| RC18 | نسخ واسع INV-08 | B/I مرجح | preview scoped وsnapshot، قياس قبل تغيير العقد |
| RC19 | مؤشرات غير متاحة W-07 | I/B؛ القاعدة تمنع الصفر الوهمي | unavailable صريح أو حذف مؤشر غير مفيد |
| RC20 | كثرة PRs W-08 | Process | مراجعة backlog ومالك وقرار لكل PR |

## كيف نحدد المسؤولية دون تخمين؟
لكل finding: سجل SHA ومسار ودليل، نص القاعدة وتاريخها، API متاح وقت التنفيذ، سبب الاستثناء، اختبار يمنع التكرار. إذا القاعدة واضحة والـAPI صالح ولم يستخدم: I. إذا API غير كاف: C/T. إذا القاعدة غامضة: R/S. إذا العقد غير موجود: B. إذا مر رغم حارس متوقع: Q بعد فحص الحارس. لا تحكم على عمل قديم بقواعد أحدث دون توضيح.
مثال INV-01: fromSource موجود؛ افحص adapter catalog وملاءمته للمصفوفة والباركود قبل اقتراح Core جديد. مثال HR-01: وثيقة pending تؤكد نقص backend، فلا تعالج الذرية بإضافة dialog.

## قرارات تحتاج اعتماد المالك
- سياسة local bounded مع ميزانية قابلة للقياس لا رقم عشوائي.
- سياسة atomic/partial لكل عملية؛ حدود concurrency وidempotency.
- اعتماد مراجعة UX الاستشارية لكل شاشة وتحديد ما يتطلب موافقة.
- توحيد الشجرة والمستندات والـworkspace بعد إثبات مستهلكين أو مبرر معماري قوي.
- لا تغيير لمعيار أو Skill أو API أو SQL في هذه الحزمة.

## مصادر
[AGENTS](../../AGENTS.md)، [standard](../ui/screen_standard.md)، [study](../ui/screen_study_rules.md)، [picker](../ui/entity_picker.md)، [decision](../ui/screen_type_decision.md)، [gaps](../ui/core_gaps.md)، [build-screen](../../.agents/skills/build-screen/SKILL.md)، [screen-builder](../../.agents/skills/screen-builder/SKILL.md)، [CI](../../.github/workflows/flutter-ci.yml).
تقارير [Weekly](WEEKLY_UI_CORE_SKILLS_AUDIT_2026-12-28.md)، [Catalog](CATALOG_UI_CORE_AUDIT_2026-12-27.md)، [Pricing/Parties](PRICING_PARTIES_UI_CORE_AUDIT_2026-12-27.md)، [Finance](FINANCE_UI_CORE_ARCHITECTURE_AUDIT_2026-12-28.md)، [Purchasing/Org](PURCHASING_ORG_UI_CORE_AUDIT_2026-12-28.md)، [POS](POS_UI_CORE_ARCHITECTURE_AUDIT_2026-12-28.md)، [Inventory](INVENTORY_UI_CORE_ARCHITECTURE_AUDIT_2026-12-28.md)، [Accounting](ACCOUNTING_UI_CORE_ARCHITECTURE_AUDIT_2026-12-28.md)، [HR/Payroll](HR_PAYROLL_UI_CORE_ARCHITECTURE_AUDIT_2026-12-28.md).
لم تعد قراءة كل التقارير بنداً بنداً في هذه الجولة؛ المصفوفة تجميع موضوعي أولي وليست traceability كاملة. لم تُفحص جميع Skills/recipes/guards أو تشغيل التطبيق. تابع [تصميم القوالب](PROPOSED_SCREEN_TEMPLATE_BLUEPRINTS_2026-12-28.md) و[خطة التطوير](PROPOSED_SKILLS_CORE_EVOLUTION_PLAN_2026-12-28.md).
