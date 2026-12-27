---
name: ui-review
description: Use when reviewing the visual behavior of an implemented screen.
---

# مراجعة واجهة منفّذة

استخدمها بعد التنفيذ لمراجعة العرض والتفاعل. مرحلة التخطيط يُرشد إليها [screen-spec](../screen-spec/SKILL.md).

1. راجع Screen Design Brief ومواصفة الشاشة عند انطباقها، وشغّل الفحوص المتاحة وفق [التحقق البصري](../../../docs/ui/visual_verification.md).
2. قارن الحالات بـ[إرشادات UI/UX](../../../docs/design/UI_UX_GUIDELINES.md) و[قواعد التخطيط](../../../docs/ui/layout_rules.md).
3. عند شمول الإصلاح في نطاق المهمة، أصلح ضمن جولتين كحد أقصى وأعد الفحص بعد كل جولة. سجّل ما بقي للمراجعة.
4. سلّم جدول النتائج وفق وثيقة التحقق البصري، مع الأدلة لكل حالة وأسباب ما تعذّر التحقق منه.

الحاكمية بالترتيب هي الحراس ثم [AGENTS.md](../../../AGENTS.md) ثم وثائق `docs/ui` ثم المهارات.

## Screen standard acceptance

- [ ] Follow the [mandatory standard](../../../docs/ui/screen_standard.md) for the selected type. Verify server counts and aggregates, required cards and search, two sorting keys and explicit display currency.
- [ ] Check the shared field shell, defaults and opening context, detail anatomy and the fixed guarded operation footer where applicable.
- [ ] Verify permissions, state and responsive behavior, and link any owner-approved exception.
