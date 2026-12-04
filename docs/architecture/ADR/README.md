# سجل القرارات المعمارية

تسجل ADRs القرارات التي تؤثر في بنية التطبيق أو حدوده أو قيوده طويلة الأمد.

## القرارات المعتمدة

- [ADR-0007: عقد الإضافة السريعة للكيانات البسيطة عبر Core](0007-feature-integration-contracts.md)
- [ADR-0008: تطبيق حوار الإضافة السريعة داخل الشاشة](0008-inline-quick-create-application.md)

- [ADR-0001: حدود Core والمرجع المعتمد لوثائق المعمارية](0001-core-boundaries-and-documentation-authority.md)
- [ADR-0002: نمذجة الحالات واختيار Cubit أو Bloc وموضع freezed](0002-state-modeling-and-bloc-vs-cubit.md)
- [ADR-0003: اعتماد Ledger Design System للثيم والتوكنز](0003-ledger-design-system.md)
- [ADR-0004: الاستيراد بين الميزات عبر ملف routes فقط](0004-feature-imports-through-routes-only.md)
- [ADR-0005: نوع `Money` و`AmountFormatter` (C13)](0005-money-type-and-amount-formatter.md)
- [ADR-0006: دورة حياة لقطة صلاحيات المستخدم (C47)](0006-access-snapshot-lifecycle.md)

## إضافة ADR

1. استخدم الرقم التالي المكوّن من أربعة أرقام.
2. سجّل الحالة والتاريخ والسياق والقرار والنتائج والتحقق.
3. اجعل القرار محدداً، واربطه بإرشادات التنفيذ بدلاً من نسخها.
4. لا تصف مقترحاً غير متحقق منه بأنه منفذ أو مفروض.
5. حدّث هذا الفهرس عند إضافة سجل جديد.

الحالات: **مقترح**، **معتمد**، **مستبدل**، أو **ملغى**.
