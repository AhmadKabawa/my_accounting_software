---
name: new-feature
description: Use when creating a feature that needs its own layers, dependencies, and tests.
---

# إنشاء ميزة

استخدمها عند تأسيس ميزة جديدة. مهمة شاشة داخل ميزة قائمة تتبع مسار الشاشة المعني.

1. حدّد حدود الميزة والملفات والـDI اللازمة باستخدام [FEATURE_TEMPLATE](../../../docs/architecture/FEATURE_TEMPLATE.md).
2. إذا شملت الميزة شاشة جديدة، ابدأ مسارها بـ[build-screen](../build-screen/SKILL.md). عند تصنيفها كقائمة CRUD، اتبع [وصفة CRUD](../../../docs/ui/new_crud_feature_recipe.md).
3. نفّذ التغييرات والاختبارات المطلوبة، وراجع اكتمال الميزة عبر [FEATURE_CHECKLIST](../../../docs/architecture/FEATURE_CHECKLIST.md).

الحاكمية بالترتيب هي الحراس ثم [AGENTS.md](../../../AGENTS.md) ثم وثائق `docs/ui` ثم المهارات.
