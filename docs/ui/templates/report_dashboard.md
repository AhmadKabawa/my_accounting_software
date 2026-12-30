# بطاقة قالب التقرير ولوحة المؤشرات — V1

[الوصفة الحاكمة](../recipes/report_dashboard.md) · [عقد البيانات](../screen_data_contract.md) · [شجرة النوع](../screen_type_decision.md).

**متى يستخدم؟** الإجابة عن أسئلة الأعمال بقيم موثوقة ومجمعة؛ module overview ليس تقريراً.

## تخطيط منطقي
```text
[Title / Branch / Period / Currency]
[Metrics from trusted aggregates]
[Trend if supported] [Breakdown]
[Drill-down table / Export if authorized]
Phone: metrics then relevant breakdown/table
```

| المنطقة | Core فعلي | الالتزام |
|---|---|---|
| إطار | DashboardTemplate.sections للأقسام المرنة أو DashboardTemplate(cards,state) أو AppPageBody/AppPageHeader | role-filter cards؛ report ليس قالباً Core جديداً |
| ملخص | ListStatsBar / AppCard | metric definition، units/freshness |
| نتائج | AppDataTable + DataTableColumn.numeric | query مطابق لنطاق التجميع، لا chart بلا عقد |
| أفعال | drill-down/export via authorized callback | same filter/permission/as-of، no mutations on aggregate |

## الحالات وعقد البيانات
توثيق معنى كل metric ومصدره وفترته/timezone وتصفية الفرع والعملة. لا cross-currency sum. حافظ على نجاح بطاقة مستقلة عند فشل أخرى مع إظهار incomplete وما لم يتوفر، لا صفر مخترع. اختبار aggregate على مصدر مصرح وdrill-down/export query. تمييز loading/refresh، empty/no-results، denied/not-found، error/partial وdirty/busy/pending/conflict عند انطباقها. السلوك والحالات غير المتاحة معلّلان في Brief.

## مراجعة UX وقيود التصميم
راجع [ui-ux-pro-max](../../../.agents/skills/ui-ux-pro-max/SKILL.md) 2.15.0 و[screen-layout-architect](../../../.agents/skills/screen-layout-architect/SKILL.md): Flutter 13/25/43/44 (قيود العرض، async، semantics/large fonts) وUX 28/33/36/37 (focus/error/contrast/status). استخدم Core tokens في نسخة Flutter المشروع؛ لا تستورد مكوّناً أو مقاساً من المرجع الاستشاري.

## المرجع والقبول
[HomeScreen](../../../lib/app/features/home/presentation/pages/home_screen.dart) يمرر مؤشرات حقيقية مصفاة بالدور إلى DashboardTemplate؛ عدم وجود indicators إنتاجية لا يبرر اختلاقها. [DashboardTemplate](../../../lib/app/core/presentation/widgets/app_page_template/dashboard_template.part.dart) يحمل cards/state/errorKey/emptyState. اختبارات 360/600/900/1200 RTL/LTR والثيمين، النص الكبير، keyboard والتفاعل؛ سجّل ما اجتاز فعلياً حسب [مستويات التحقق](../visual_verification.md).
