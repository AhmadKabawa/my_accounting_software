# بطاقة قالب الهرمية — V1

[الوصفة الحاكمة](../recipes/hierarchy.md) · [عقد البيانات](../screen_data_contract.md) · [شجرة النوع](../screen_type_decision.md).

**متى يستخدم؟** استكشاف وإدارة علاقات parent-child حقيقية، كدليل الحسابات. الفهارس المسطحة عند كل مستوى تستخدم CrudListScreen؛ لا تستعمل الهرمية كاستثناء عام.

## تخطيط منطقي
```text
[Title / scope / search] [Allowed add]
[Parent node > children] | [Selected node context]
[Expand / child result / row actions]
Phone: [Parent context] [children] [selected context below]
```

| المنطقة | Core فعلي | الالتزام |
|---|---|---|
| إطار | AppPageBody + AppPageHeader + AppCard | مصدر حقيقي؛ tree خاص بالميزة عند حاجة مثبتة |
| العقدة | AppCollapsible إن ناسب + AppRowActions | identity/path/parent ID؛ expansion مستقل |
| الأبناء | CRUD engine للقائمة المسطحة | تحميل scoped عند الطلب؛ no nested scroll |
| الأفعال | EntityEditor + permission | إضافة/نقل فقط وفق سياسة الأب/الدورة/العمق |

## الحالات وعقد البيانات
لا تعرض فروعاً محجوبة كempty. احفظ توسيع العقدة لنفس النطاق فقط. ميز خطأ/تحميل الطفل عن الأب، وألغ الرد عند تغير parent. لا تعِد ترتيب الشجرة أو تحزر دورة/رصيد. اختبر cycle policy وcentral/unassigned scope كما يحدد العقد. تمييز loading/refresh، empty/no-results، denied/not-found، error/partial وdirty/busy/pending/conflict عند انطباقها. السلوك والحالات غير المتاحة معلّلان في Brief.

## مراجعة UX وقيود التصميم
راجع [ui-ux-pro-max](../../../.agents/skills/ui-ux-pro-max/SKILL.md) 2.15.0 و[screen-layout-architect](../../../.agents/skills/screen-layout-architect/SKILL.md): Flutter 13/25/43/44 (قيود العرض، async، semantics/large fonts) وUX 28/33/36/37 (focus/error/contrast/status). استخدم Core tokens في نسخة Flutter المشروع؛ لا تستورد مكوّناً أو مقاساً من المرجع الاستشاري.

## المرجع والقبول
[AccountingScreen](../../../lib/app/features/accounting/presentation/accounting_screen.dart) يركّب تبويبات الشجرة والربط عبر AppPageBody، وليس قالباً عاماً. [OrgScreen](../../../lib/app/features/org/presentation/org_screen.dart) حالياً CRUD index، لا دليل على استثناء هرمي. اختبر فتح عقدة ورفض فرع وفشل طفل ومسار deep link. اختبارات 360/600/900/1200 RTL/LTR والثيمين، النص الكبير، keyboard والتفاعل؛ سجّل ما اجتاز فعلياً حسب [مستويات التحقق](../visual_verification.md).
