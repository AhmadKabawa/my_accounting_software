---
name: screen-spec
description: Use when planning a new screen or a substantial redesign before implementation approval.
---

# مواصفة شاشة

استخدمها لتخطيط شاشة جديدة أو إعادة تصميم جوهرية حيث يلزم عقد تجربة مستخدم. عند الاستدعاء عبر [build-screen](../build-screen/SKILL.md)، استخدم تصنيف Preflight القائم وتابع بلا إعادة للقراءة، مع احترام مراجعة Brief والقرارات المعتمدة صراحة. سجّل التوصيات والقرارات التي يتوقف عليها العمل وفق المنسّق.

عند مسار متداخل أو قائمة متعددة العروض أو بطاقات ملخص أو نسخ في Brief، اقرأ [screen_study_rules](../../../docs/ui/screen_study_rules.md) وطبّقها قبل الكود.

1. في الاستدعاء المباشر اتبع [AGENTS.md](../../../AGENTS.md#preflight)، ثم صنّف المسار والأجزاء المستقلة عبر [شجرة القرار](../../../docs/ui/screen_type_decision.md) واقرأ وصفة النوع المحدد. اقتصر في قراءة `backend` و`product` والسيناريوهات على الأقسام المرتبطة فعليًا بالشاشة.
2. عند الحاجة إلى سياق UX أو قرار تخطيط، راجع [إرشادات UI/UX](../../../docs/design/UI_UX_GUIDELINES.md) و[دليل البناء](../../../docs/design/SCREEN_BUILD_PLAYBOOK.md) بحسب المحفز.
3. عند وجود عقد بيانات أو صلاحيات أو اتصال، اقرأ القسم المعني من [DATA_MODEL](../../../docs/backend/DATA_MODEL.md) و[GET_MY_ACCESS](../../../docs/backend/GET_MY_ACCESS.md) و[SUPABASE_API_INTEGRATION](../../../docs/backend/SUPABASE_API_INTEGRATION.md) و[الهجرات المعلقة](../../../docs/backend/pending_migrations/). طابق ذلك مع `repository` و`model` الفعليين وسجّل حالة الهجرة؛ أكمل [screen-data-contract](../screen-data-contract/SKILL.md) في الـBrief عند كل نوع.
4. عند وجود قرار تنقل أو اعتماد، راجع الجزء المعني من [خريطة التنقل](../../../docs/product/ERP_Screen_Navigation_Map.md) و[خريطة الاعتماديات](../../../docs/product/ERP_System_Dependency_Map.md) و[السيناريوهات](../../../docs/product/scenarios/). تحقّق من [V1](../../../docs/product/V1_SCOPE.md) و[V2](../../../docs/product/V2_SCOPE.md) و[القرارات المفتوحة](../../../docs/OPEN_DECISIONS.md) عندما يمس القرار النطاق أو عملًا مؤجلًا.
5. راجع [مواصفة الميزة](../../../docs/design/specs/) ومواصفة شاشة مجاورة أو اثنتين عند الحاجة إلى حسم سلوك مشترك.
6. املأ [قالب المواصفة](../../../docs/design/SCREEN_UIUX_SPEC_TEMPLATE.md) مع [قائمة الاكتشاف](../../../docs/design/SCREEN_UX_DISCOVERY_CHECKLIST.md). سلّم تخطيطين نصيين بـASCII، وتوصية مبررة، وجدول «قرارات تحتاج موافقة» وفق القائمة.
7. سلّم المواصفة إلى [build-screen](../build-screen/SKILL.md) لاستكمال العمل. في طلب المواصفة المستقل سلّمها للاعتماد قبل التنفيذ.

الحاكمية بالترتيب هي الحراس ثم [AGENTS.md](../../../AGENTS.md) ثم وثائق `docs/ui` ثم المهارات.
