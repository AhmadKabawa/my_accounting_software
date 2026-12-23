# سجل القرارات المعمارية

تسجل ADRs القرارات التي تؤثر في بنية التطبيق أو حدوده أو قيوده طويلة الأمد.

## القرارات المعتمدة

- [ADR-0001: حدود Core والمرجع المعتمد لوثائق المعمارية](0001-core-boundaries-and-documentation-authority.md) — **معتمد**، 2026-11-04.
- [ADR-0002: نمذجة الحالات واختيار Cubit أو Bloc وموضع freezed](0002-state-modeling-and-bloc-vs-cubit.md) — **معتمد**، 2026-11-08.
- [ADR-0003: اعتماد Ledger Design System للثيم والتوكنز](0003-ledger-design-system.md) — **معتمد**، 2026-11-15.
- [ADR-0004: الاستيراد بين الميزات عبر ملف routes فقط](0004-feature-imports-through-routes-only.md) — **معتمد**، 2026-11-16.
- [ADR-0005: نوع `Money` و`AmountFormatter` (C13)](0005-money-type-and-amount-formatter.md) — **معتمد**، 2026-11-16.
- [ADR-0006: دورة حياة لقطة صلاحيات المستخدم (C47)](0006-access-snapshot-lifecycle.md) — **مقترح منفذ على فرع العمل للمراجعة**، 2026-11-17.
- [ADR-0007: عقد الإضافة السريعة للكيانات البسيطة عبر Core](0007-feature-integration-contracts.md) — **معتمد**، 2026-12-05.
- [ADR-0008: تطبيق حوار الإضافة السريعة داخل الشاشة](0008-inline-quick-create-application.md) — **مستبدل في مسار المنتقي بـ ADR-0009**، 2026-12-05.

- [ADR-0009: توحيد الإضافة السريعة عبر المحرر الكامل](0009-quick-create-unified.md) — معتمد، 2026-12-06؛ يحلّ محل مسار المنتقي في ADR-0008.
- [ADR-0010: خط الطباعة الموحد](0010-print-pipeline.md) — معتمد، 2026-12-15.

## إضافة ADR

1. استخدم الرقم التالي المكوّن من أربعة أرقام.
2. سجّل الحالة والتاريخ والسياق والقرار والنتائج والتحقق.
3. اجعل القرار محدداً، واربطه بإرشادات التنفيذ بدلاً من نسخها.
4. لا تصف مقترحاً غير متحقق منه بأنه منفذ أو مفروض.
5. حدّث هذا الفهرس عند إضافة سجل جديد.

الحالات: **مقترح**، **معتمد**، **مستبدل**، أو **ملغى**.

- [ADR 0011 — Product WorkPanel and VariantScope](0011-product-work-panel.md)
- [ADR 0012 — Product-first rollups](0012-product-first-rollups.md) — accepted design, partial implementation; 2026-12-22.
