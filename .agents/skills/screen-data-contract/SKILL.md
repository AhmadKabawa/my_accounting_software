---
name: screen-data-contract
description: Use during screen preflight and review to verify the actual data, query, access, mutation and backend contract before presentation implementation.
---

# عقد بيانات الشاشة

ابدأ من [AGENTS.md](../../../AGENTS.md) وتصنيف [شجرة الأنواع](../../../docs/ui/screen_type_decision.md). استخدم [عقد البيانات الحاكم](../../../docs/ui/screen_data_contract.md) كجزء من Brief، وليس مواصفة موازية.

1. افحص مالك الكيان وملفات Domain/Data/DI والاستعلام الفعلي، ووثائق backend والهجرات ذات العلاقة. سجل ما هو مثبت في الكود وما يحتاج نشرًا أو قرارًا.
2. اربط القراءة والفلترة والفرز والترقيم والإحصاءات والاختيارات بالنطاق نفسه. حدد حالات العرض المتاحة، وراجع تغيّر الصلاحية والرد المتأخر.
3. اربط العمليات بالصلاحية والحالة والتحقق والذرية وإعادة المحاولة الآمنة. إذا لم يدعم العقد فعلاً فاجعله غير متاح؛ لا تخترع RPC أو مجاميع مالية. واجهة العرض تتعامل مع Domain لا transport.
4. اربط كل شرط باختبار مقصود حسب [التحقق بحسب القدرات](../../../docs/ui/verification_by_capability.md). سلّم عقد البيانات إلى build-screen، أو نتيجة المراجعة إلى pre-pr-review. ارفع الجزء المانع للمالك وفق استقلالية المنسّق.

الحاكمية بالترتيب هي الحراس ثم AGENTS.md ثم وثائق المشروع ثم المهارات.
