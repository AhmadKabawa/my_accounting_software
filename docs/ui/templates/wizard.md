# بطاقة قالب المعالج متعدد الخطوات — V1

[الوصفة الحاكمة](../recipes/wizard.md) · [عقد البيانات](../screen_data_contract.md) · [شجرة النوع](../screen_type_decision.md).

**متى يستخدم؟** عملية لها prerequisities مرتبة فعلاً. إذا يكفي نموذج واحد استخدم Editor، لا خطوات مصطنعة.

## تخطيط منطقي
```text
[Title] [Step progress]
[Current step context / fields]
[Field errors / prerequisites]
[Back] [Next or Finish]
```

| المنطقة | Core فعلي | الالتزام |
|---|---|---|
| إطار | WizardScaffold + AppStep / AppStepper | currentIndex, onStepChanged, stepBuilder |
| State | feature-owned draft + typed step validation | validateStep / canAdvance؛ Back يحتفظ بالقيم |
| الإجراء | onFinish + guarded FormPageTemplate | إرسال نهائي durable واحد؛ dirty/saving/guard |
| استئناف | فقط عقد persisted draft موثق | نطاق وversion/reconcile، لا hidden writes |

## الحالات وعقد البيانات
كل خطوة تملك input/validation والاعتماد على السابقة. عند تغيّر scope احمِ المدخلات المصرح بها ولا تسمح باستعمال stale. عند finish أعد التحقق والصلاحية وbusy؛ timeout pending لا retry أعمى. اختبر رجوع/تقدم، خطأ prerequisite وعدم تكرار finish، dirty exit. تمييز loading/refresh، empty/no-results، denied/not-found، error/partial وdirty/busy/pending/conflict عند انطباقها. السلوك والحالات غير المتاحة معلّلان في Brief.

## مراجعة UX وقيود التصميم
راجع [ui-ux-pro-max](../../../.agents/skills/ui-ux-pro-max/SKILL.md) 2.15.0 و[screen-layout-architect](../../../.agents/skills/screen-layout-architect/SKILL.md): Flutter 13/25/43/44 (قيود العرض، async، semantics/large fonts) وUX 28/33/36/37 (focus/error/contrast/status). استخدم Core tokens في نسخة Flutter المشروع؛ لا تستورد مكوّناً أو مقاساً من المرجع الاستشاري.

## المرجع والقبول
[WizardScaffold](../../../lib/app/core/presentation/widgets/wizard_scaffold/wizard_scaffold.dart) controlled steps/validateStep/onFinish. [ProductWizardPage](../../../lib/app/features/catalog/products/details/wizard/presentation/pages/product_wizard_page.dart) workflow قائم يملك draft/lookup؛ لا تدّع أنه قالب عام. اختبارات 360/600/900/1200 RTL/LTR والثيمين، النص الكبير، keyboard والتفاعل؛ سجّل ما اجتاز فعلياً حسب [مستويات التحقق](../visual_verification.md).
