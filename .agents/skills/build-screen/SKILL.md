---
name: build-screen
description: 'Use when asked to implement, build, redesign or migrate a screen (e.g. "نفذ شاشة X").'
---

# منسّق بناء الشاشة

استخدمه لرحلة تنفيذ الشاشة كاملة. طلب مواصفة مستقلة يبدأ من [screen-spec](../screen-spec/SKILL.md).

- **P0** افحص القدرات وسجّلها وفق [التحقق بحسب القدرات](../../../docs/ui/verification_by_capability.md). ابدأ من شجرة نظيفة على فرع المهمة المصرح به واحفظ تغييرات المستخدم. نفّذ Preflight في [AGENTS.md](../../../AGENTS.md#preflight) مرة لكل مهمة، واقرأ المهارة الفرعية عند بدء مرحلتها.
- **P1** صنّف النوع والأجزاء المستقلة عبر [شجرة القرار](../../../docs/ui/screen_type_decision.md)، وحدّد الوضع، شاشة جديدة أو إعادة تصميم أو ترحيل. يكفي Screen Design Brief لقوائم CRUD والقراءة والإعدادات البسيطة. أكمل الـBrief عبر [screen-spec](../screen-spec/SKILL.md) للأنواع الأخرى، ومنها المركب والهرمي والتفاصيل برحلة جديدة والمعالج والتقارير. اعتمد التوصيات القابلة للعكس وسجّلها وتابع.
- عند مسار متداخل أو قائمة متعددة العروض أو بطاقات ملخص أو نسخ في Brief، اقرأ [screen_study_rules](../../../docs/ui/screen_study_rules.md) واعرض Brief على المالك قبل Dart؛ لا تعِد طلب الموافقة على قرارات معتمدة صراحة.
- **P1.5** أكمل [screen-data-contract](../screen-data-contract/SKILL.md) لكل شاشة وقسم مستقل؛ راجع [ui-ux-pro-max](../ui-ux-pro-max/SKILL.md) استشارياً وسجّل ما اعتمد أو لم يناسب النظام. للمركب أو إعادة تصميم جوهرية استعن بـ[screen-layout-architect](../screen-layout-architect/SKILL.md) و[screen-ux-review](../screen-ux-review/SKILL.md) قبل Dart. راعِ اعتماد المالك وفق P1.
- **P2** تحقق من API القائمة عبر [core-usage](../core-usage/SKILL.md) أولاً، وعالج فجوة Core عبر [core-change](../core-change/SKILL.md) بتغيير إضافي في commit مستقل. عند تعذّر حل إضافي سجّل القرار المطلوب حسب الاستقلالية أدناه، واحفظ التزام الشاشة بعقد Core.
- **P3** نفّذ بـ[screen-builder](../screen-builder/SKILL.md) وسجّل الشاشة في [screen registry](../../../docs/ui/screen_registry.md). عند الترحيل احفظ السلوك وحدّث الاختبارات والتسجيل، وأزل الاستثناء المتقاعد من [السجل المطبّق](../../../test/architecture/crud_exceptions.dart) وأي ذكر خاص بالشاشة من [وثيقة الاستثناءات](../../../docs/ui/screen_exceptions.md) في التغيير نفسه. اقرأ [flutter-fix-layout-issues](../flutter-fix-layout-issues/SKILL.md) فقط عند ظهور overflow أو خطأ قيود فعلي في مخرجات الاختبار أو CI.
- **P4** نفّذ مسار [التحقق بحسب القدرات](../../../docs/ui/verification_by_capability.md) وسجّل النتائج الفعلية.
- **P5** طبّق [ui-review](../ui-review/SKILL.md) مع إعادة التحقق، بحد أقصى جولتي إصلاح.
- **P6** شغّل [pre-pr-review](../pre-pr-review/SKILL.md) للقراءة فقط. طبّق إصلاحات المراجعة خارجها وأعد التحقق. افتح PR مسودة عند توفر الدفع؛ لا تدمج إلا بتفويض المالك وبعد CI كامل ناجح للرأس المعني. وإلا سلّم الكوميتات المحلية وسجّل سبب التعذّر.
- **P7** أرفق في وصف الـPR القدرات وجدول «ما تحقق وبأي وسيلة» والقرارات الافتراضية وما بقي دون تحقق، بما فيه Windows والهاتف الحقيقي وRLS الفعلي عند انطباقها. عند خطأ مؤكد استدعِ [learn-from-mistake](../learn-from-mistake/SKILL.md)؛ وثّق السبب والإصلاح واختبار الانحدار في السجل الحاكم. اقتراح حارس عام يحتاج إثبات النمط ومراجعة مستقلة؛ لا تغيّر الحارس تلقائياً ولا تترك السبب المؤكد مفقوداً.

**الاستقلالية.** اتخذ القرارات القابلة للعكس بالتوصية وسجّلها دون إيقاف العمل للأسئلة. حدّد الجزء المتأثر عندما تغيب قاعدة مالية أو مخزنية أو قاعدة ترحيل، أو ينقص عقد backend أو RLS، أو يتغير نموذج الصلاحيات، أو يلزم تغيير Core غير إضافي أو حذف API مهملة، أو يتعارض مصدران حاكمان، أو يلزم إجراء مدمر للبيانات. نفّذ العمل المستقل، وأجّل الجزء المتأثر إلى قرار موثق.

اكتب لكل قرار توصية وأثرًا في «قرارات تحتاج موافقتك» في وصف الـPR وفي [BACKEND_REQUESTS.md](../../../docs/backend/BACKEND_REQUESTS.md)، وأنشئ السجل عند غيابه. إذا منع حارس الحجم إضافة الطلب إلى السجل، أرفقه في وصف الـPR أو تقرير التسليم واذكر قيد السجل.

الحاكمية بالترتيب هي الحراس ثم [AGENTS.md](../../../AGENTS.md) ثم وثائق `docs/ui` ثم مهارات المشروع ثم المهارات الخارجية.

## Screen standard acceptance

- [ ] Follow the [mandatory standard](../../../docs/ui/screen_standard.md) for the selected type. Verify server counts and aggregates, required cards and search, two sorting keys and explicit display currency.
- [ ] Check the shared field shell, defaults and opening context, detail anatomy and the fixed guarded operation footer where applicable.
- [ ] Verify permissions, state and responsive behavior, and link any owner-approved exception.
