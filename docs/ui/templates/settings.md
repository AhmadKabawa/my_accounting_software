# بطاقة قالب الإعدادات — V1

[الوصفة الحاكمة](../recipes/settings.md) · [عقد البيانات](../screen_data_contract.md) · [شجرة النوع](../screen_type_decision.md).

**متى يستخدم؟** تعديل أو قراءة سياسة فعالة لنطاق مستخدم/فرع/نظام. لا CRUD bulk أو مؤشرات وهمية.

## تخطيط منطقي
```text
[Title / scope]
[Effective value | override/source]
[Policy sections / short explanations / controls]
[Save / Restore only when supported]
```

| المنطقة | Core فعلي | الالتزام |
|---|---|---|
| إطار | SettingsPageTemplate / AppPageSection | سياق وstate، مجموعات لها غرض |
| حقل | AppSwitch / AppTextField / fixed enum picker | مفتاح مرئي/تسمية، value حقيقية وdisabled read-only |
| تعديل | guarded save أو verified immediate action | نمط commit واحد، dirty/busy/error |
| تبعات | AppText + confirm dialog عند اللزوم | أثر التغيير، effective/inherited/override |

## الحالات وعقد البيانات
عرّف مصدر القيمة والـinheritance وscope والـpermission قبل العرض. لا default آمن من عند العميل لمجهول. اختبر persistence وrollback/retry ورفض تغيير حساس وتبعات تغير الفرع، واحفظ البيانات المدخلة إلى أن تتأكد الكتابة. تمييز loading/refresh، empty/no-results، denied/not-found، error/partial وdirty/busy/pending/conflict عند انطباقها. السلوك والحالات غير المتاحة معلّلان في Brief.

## مراجعة UX وقيود التصميم
راجع [ui-ux-pro-max](../../../.agents/skills/ui-ux-pro-max/SKILL.md) 2.15.0 و[screen-layout-architect](../../../.agents/skills/screen-layout-architect/SKILL.md): Flutter 13/25/43/44 (قيود العرض، async، semantics/large fonts) وUX 28/33/36/37 (focus/error/contrast/status). استخدم Core tokens في نسخة Flutter المشروع؛ لا تستورد مكوّناً أو مقاساً من المرجع الاستشاري.

## المرجع والقبول
[SystemSettingsScreen](../../../lib/app/features/system_settings/presentation/pages/system_settings_screen.dart) يستعمل FormPageTemplate وبطاقات سياسة وread-only. هذا مثال سلوك فعلي، لا دليل أنه migrated إلى SettingsPageTemplate. اختبارات 360/600/900/1200 RTL/LTR والثيمين، النص الكبير، keyboard والتفاعل؛ سجّل ما اجتاز فعلياً حسب [مستويات التحقق](../visual_verification.md).
