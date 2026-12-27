---
name: core-change
description: Use when adding or changing a shared Core API, behavior, or contract.
---

# تغيير Core

استخدمها حين يتغيّر عقد Core أو سلوكه. اكتشاف API قائم وإعادة استخدامه يتبعان [core-usage](../core-usage/SKILL.md).

1. حدّد القدرة عبر [CORE_MAP](../../../docs/architecture/CORE_MAP.md)، واقرأ المصدر وابحث عن المستهلكين والاختبارات. راجع [CORE_USAGE](../../../docs/architecture/CORE_USAGE.md) عند الحاجة إلى مثال و[core_gaps](../../../docs/ui/core_gaps.md) عند وجود فجوة.
2. صمّم التغيير ليكون إضافيًا ومتوافقًا افتراضيًا، وراجع أي أثر على المستهلكين وفق [قواعد المعمارية](../../../docs/architecture/ARCHITECTURE_RULES.md).
3. اختبر العقد والسلوك لدى المستهلكين المتأثرين. حدّث الوثائق المعنية وأضف مدخل [CORE_CHANGELOG](../../../docs/core/CORE_CHANGELOG.md) مع الشواهد في commit مستقل للتغيير.

الحاكمية بالترتيب هي الحراس ثم [AGENTS.md](../../../AGENTS.md) ثم وثائق `docs/ui` ثم المهارات.
