# بطاقة قالب حوار العملية القصيرة — V1

[الوصفة الحاكمة](../recipes/transaction_dialog.md) · [عقد البيانات](../screen_data_contract.md) · [شجرة النوع](../screen_type_decision.md).

**متى يستخدم؟** عملية قصيرة scoped على سجل معروف (سند/تسوية) ذات نموذج واحد وfooter. صنّف parent منفصلاً.

## تخطيط منطقي
```text
[Title / identity / remaining]
[Amount / currency / party / date / account]
[Validation / impact / pending]
[Fixed summary]
[Cancel] [Approved submit or draft/post]
```

| المنطقة | Core فعلي | الالتزام |
|---|---|---|
| إطار | showTransactionDialog + EntityEditor | safe viewport للهاتف، sizing من Core |
| حقول | FormSection + FormFieldRow + AppFieldShell | controls موحدة وlabels واضحة/error near field |
| ملخص | footerSummary / Money | عملة الحساب والأثر، لا تجميع عملات |
| إجراء | EntityEditorOutcome/secondaryAction عند عقد حقيقي | busy/dirty/confirm; one scroll، لا duplicate submit |

## الحالات وعقد البيانات
عقد العملية/الحالة/الصلاحية من backend؛ amount وrounding صريحان. save draft/post منفصلان فقط عند دعم الخادم، idempotency/reconciliation لرد مفقود، عدم فقد القيم بفشل، لا تكرار العملية عند إغلاق الحوار. اختبار back/close أثناء busy، صرف/رفض permission وtimeout/commit. تمييز loading/refresh، empty/no-results، denied/not-found، error/partial وdirty/busy/pending/conflict عند انطباقها. السلوك والحالات غير المتاحة معلّلان في Brief.

## مراجعة UX وقيود التصميم
راجع [ui-ux-pro-max](../../../.agents/skills/ui-ux-pro-max/SKILL.md) 2.15.0 و[screen-layout-architect](../../../.agents/skills/screen-layout-architect/SKILL.md): Flutter 13/25/43/44 (قيود العرض، async، semantics/large fonts) وUX 28/33/36/37 (focus/error/contrast/status). استخدم Core tokens في نسخة Flutter المشروع؛ لا تستورد مكوّناً أو مقاساً من المرجع الاستشاري.

## المرجع والقبول
[Payment transaction dialog](../../../lib/app/features/finance/payments/presentation/pages/payment_transaction_dialog.dart) يستخدم showTransactionDialog، EntityEditorConfig وfooterSummary وsecondaryAction. لا تنقل إجراءات سند الدفع إلى معاملات أخرى بلا عقد. اختبارات 360/600/900/1200 RTL/LTR والثيمين، النص الكبير، keyboard والتفاعل؛ سجّل ما اجتاز فعلياً حسب [مستويات التحقق](../visual_verification.md).
