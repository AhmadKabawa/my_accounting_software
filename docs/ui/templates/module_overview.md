# بطاقة قالب مركز الوحدة — V1

[الوصفة الحاكمة](../module_overview.md) · [عقد البيانات](../screen_data_contract.md) · [شجرة النوع](../screen_type_decision.md).

**متى يستخدم؟** مدخل وحدات Sidebar متعددة الوجهات؛ اكتشاف الشاشات والتنقل فقط، لا dashboard مستنسخ.

## تخطيط منطقي
```text
[Module title] [Search destinations]
[Group title] [Route card] [Route card]
[Next group] [Authorized destination]
Phone: grouped cards reflow, no redundant tree
```

| المنطقة | Core فعلي | الالتزام |
|---|---|---|
| إطار | AppModuleOverviewTemplate | search/group/no results من Core |
| مجموعة | AppModuleOverviewSection | مثل تنظيم Sidebar الحقيقي |
| وجهة | AppModuleOverviewEntry(icon,titleKey,descriptionKey,onOpen) | route موجود، AppModuleOverviewCard؛ description مفيدة |
| metadata | cardBuilder فقط بعقد حقيقي | لا KPI/عنصر placeholder؛ no duplicated navigation model |

## الحالات وعقد البيانات
Sidebar هو الشجرة الحاكمة: أي تغيير وجهة راجع route registry وdeep links والحارس والـbreadcrumb وحقوق الدخول. أخفِ وجهة غير متاحة، لكن لا تعتبر هذا authorization. search يطابق title/description/group. لا placeholder لمشروع مستقبلي ولا card لا يفتح. احفظ dirty forms عند الانتقال. تمييز loading/refresh، empty/no-results، denied/not-found، error/partial وdirty/busy/pending/conflict عند انطباقها. السلوك والحالات غير المتاحة معلّلان في Brief.

## مراجعة UX وقيود التصميم
راجع [ui-ux-pro-max](../../../.agents/skills/ui-ux-pro-max/SKILL.md) 2.15.0 و[screen-layout-architect](../../../.agents/skills/screen-layout-architect/SKILL.md): Flutter 13/25/43/44 (قيود العرض، async، semantics/large fonts) وUX 28/33/36/37 (focus/error/contrast/status). استخدم Core tokens في نسخة Flutter المشروع؛ لا تستورد مكوّناً أو مقاساً من المرجع الاستشاري.

## المرجع والقبول
[FinanceOverviewScreen](../../../lib/app/features/finance/presentation/finance_overview_screen.dart) يستعمل AppModuleOverviewTemplate؛ [مصدر API](../../../lib/app/core/presentation/widgets/app_module_overview/app_module_overview_template.dart) entry بcallback واضح. اختبر كل وجهة مع Sidebar بعد refactor، search، no results، رفض direct route. اختبارات 360/600/900/1200 RTL/LTR والثيمين، النص الكبير، keyboard والتفاعل؛ سجّل ما اجتاز فعلياً حسب [مستويات التحقق](../visual_verification.md).
