---
name: screen-builder
description: Use when implementing a Flutter screen based on the Screen Design Brief or specification selected by build-screen.
---

# تنفيذ الشاشة

ابدأ من [build-screen](../build-screen/SKILL.md) لاختيار المسار. يكفي Screen Design Brief بصيغة [AGENTS.md](../../../AGENTS.md#preflight) لقوائم CRUD والقراءة والإعدادات البسيطة، وتستعين بقية الأنواع بـ[screen-spec](../screen-spec/SKILL.md).

1. عند التشغيل عبر [build-screen](../build-screen/SKILL.md)، تابع من نتيجة Preflight والوصفة المحددة في المهمة. في الاستدعاء المباشر اتبع Preflight في [AGENTS.md](../../../AGENTS.md#preflight).
2. راجع Screen Design Brief في وصف التغيير واربط المواصفة عند انطباقها. حدّث الـBrief إذا تغيّر قرار التنفيذ.
3. طابق [عقد البيانات](../../../docs/ui/screen_data_contract.md) مع API الحالية وDI؛ افصل typed Domain عن transport ولا تتجاوز scope أو lifecycle. نفّذ وفق الوصفة والعقد الفعلي. سلّم التغيير إلى المنسّق للتحقق والمراجعة.

الحاكمية بالترتيب هي الحراس ثم [AGENTS.md](../../../AGENTS.md) ثم وثائق `docs/ui` ثم المهارات.

## Screen standard acceptance

- [ ] Follow the [mandatory standard](../../../docs/ui/screen_standard.md) for the selected type. Verify server counts and aggregates, required cards and search, two sorting keys and explicit display currency.
- [ ] Check the shared field shell, defaults and opening context, detail anatomy and the fixed guarded operation footer where applicable.
- [ ] Verify permissions, state and responsive behavior, and link any owner-approved exception.
