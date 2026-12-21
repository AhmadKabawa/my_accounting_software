# دليل بناء شاشة (للوكيل والمطوّر)

الغاية: دراسة كل خاصية ثم قرار مبرّر، لا نسخ كل ميزات شاشة أخرى.

## خطوات إلزامية

1. نفّذ Preflight في [AGENTS.md](../../AGENTS.md) قبل كتابة الكود، وافحص Core الفعلي.
2. استخدم تصنيف [شجرة القرار](../ui/screen_type_decision.md) والوصفة الموافقة. حدّد المستخدم وتدفق البيانات والصلاحيات. إذا تطلّب المسار في [build-screen](../../.claude/skills/build-screen/SKILL.md) مواصفة شاشة، فاستخدم [SCREEN_UIUX_SPEC_TEMPLATE](SCREEN_UIUX_SPEC_TEMPLATE.md) و[قائمة اكتشاف تجربة الشاشة](SCREEN_UX_DISCOVERY_CHECKLIST.md) لإعدادها في `docs/design/specs/`.
3. اكتب [Screen Design Brief](../ui/screen_capabilities.md): كل خاصية نعم/لا + سبب؛ مصدر كل فلتر، القيمة الافتراضية، بحث خادم/عميل، وAPI الفعلي. لا تضف ميزة بلا فائدة.
4. كل قائمة CRUD/سجل مسطحة تستخدم CrudListScreen/CrudListConfig. لمحرر كيان اتبع [editors](../ui/editors.md) و[duplicate](../ui/duplicate_rules.md). لكل كيان نفّذ [قرار منتقي الكيان](../ui/entity_picker.md).
5. التزم بـ [layout_rules](../ui/layout_rules.md): لا أبعاد ثابتة أو تلاصق، عرض مناسب للمحتوى، RTL/LTR ومكوّنات Core. عند نقص مكوّن مشترك سجّله في [core_gaps](../ui/core_gaps.md) ووسّع Core في مهمة مناسبة؛ لا تتحايل داخل الشاشة.
6. افصل المسؤوليات: pages رقيقة وwidgets/sections/dialogs؛ اتبع حدود الملفات في [AGENTS.md](../../AGENTS.md).
7. استخدم AppKey بالعربي والإنجليزي وkey_registry وفق [LOCALIZATION](../architecture/LOCALIZATION.md).
8. اختبر السلوك المعدّل، ثم راجع الحالات والتمرير والأحجام والصلاحيات والثيم والترجمة وفق [التحقق البصري](../ui/visual_verification.md). سجّل الأدلة وما بقي دون فحص.
9. عند تغيير Core أضف [CORE_CHANGELOG](../core/CORE_CHANGELOG.md) وحدّث الوثيقة في التغيير نفسه. عند خطأ جديد اربطه بـ [KNOWN_PITFALLS](../architecture/KNOWN_PITFALLS.md) وباختبار مناسب مستقبلاً.

## البوابات

راجع أسماء الاختبارات الفعلية ونطاقها وثغراتها في [enforcement.md](../ui/enforcement.md)؛ نجاح اختبار regex لا يثبت اكتمال قواعد الواجهة.
