# سجل حالة مهمة إصلاح أساس التطوير

**فرع المهمة:** `fix/development-foundation-audit` · [الخطة المتتالية](DEVELOPMENT_FOUNDATION_PLAN.md) · [ملف المالك](AUDIT_CONSOLIDATED_PLAN_2026-12-28.md).

ابدأ من السطر غير المكتمل الأعلى في الخطة. لكل مرحلة سجل: التطبيق، التحقق، الدمج، commit/CI/PR، العائق أو الخطوة التالية. حدّث السجل على الفرع عند كل نتيجة؛ لا تضع «مدمج» إلا بعد التحقق من main. سجل الحالة ليست قواعد تنفيذ أو baseline.

| مرحلة | حالة التطبيق | التحقق | دمج main | الدليل / المتبقي |
|---|---|---|---|---|
| 0A | منفذ | ناجح كاملاً | نعم — [PR #335](https://github.com/AhmadKabawa/my_accounting_software/pull/335) | استيراد 14 تقريراً (منها ملف المالك)، تقسيم آمن؛ M-02 typed failure وترجمة عند العرض؛ اختبار انحدار؛ [حالة الهجرات](../backend/MIGRATION_VERIFICATION_2026-12-28.md) |
| 1A | منفذ | ناجح كاملاً | نعم — [PR #336](https://github.com/AhmadKabawa/my_accounting_software/pull/336) | [جرد 52301500671](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52301500671): 134 مفتاحاً/149 occurrence؛ guard + منع نمو baseline في CI |
| 1B | خارج نطاق الوكيل — المالك | قياس سابق فقط؛ المالك سيشغّل dart format | لا / غير مطلوب من الوكيل | قرار المالك: تخطّ التنسيق والـformat gate؛ استمر في المشاكل الفعلية |
| 2A | منفذ في الدفعة | [preflight 52302426065 ناجح](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52302426065)؛ CI كامل معلق | لا | مهارة screen-data-contract، P1.5 UI UX Pro Max، مراجعة العقود وسجل الأخطاء |
| 3A | تحضير مستقل: بطاقة مركب وpilot مرتجع الشراء | [preflight 52302860774 ناجح](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52302860774) | لا | إظهار سقف الإرجاع بجوار الكمية؛ CI كامل بعد 2A |
| 3B | بطاقات V1 جاهزة بفرع الفحص | [preflight 52304092102 ناجح](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52304092102) | لا | CRUD، قراءة، تفاصيل؛ لا API جديدة |
| 3C | بطاقات V1 جاهزة بفرع الفحص | نفس preflight 52304092102 ناجح | لا | الأنواع الستة المتبقية + فهرس العشرة |
| 4A | إصلاح مسودة مرتجع الشراء منفذ بفرع الفحص | [preflight 52303532685 ناجح](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52303532685) | لا | حفظ draft/requestId عند scope مكافئ، fail-closed/revoke؛ ledger ودامج باقي الميزات لاحقاً |
| 4B | لم يبدأ | — | لا | POS typed reads |
| 4C | لم يبدأ | — | لا | مرتجعات/تالف وعقد المسودة، استكمال تغطية التدقيق |
| 5A | لم يبدأ | — | لا | أمان ومال وسلامة البيانات |
| 5B | لم يبدأ | — | لا | وظائف معطلة/ناقصـة |
| 5C | لم يبدأ | — | لا | التنقل والصلاحيات |
| 6A | لم يبدأ | — | لا | تقليص baseline طبقات |
| 6B | لم يبدأ | — | لا | UX والأداء |
| 7 | لم يبدأ | — | لا | قبول شامل وإقفال |

## سجل البنود والتقدم

| المعرّف | الحالة | الدليل / القرار |
|---|---|---|
| M-01 | منقول ومقسّم؛ CI ناجح ومدمج | لا زيادة في docs_size_baseline؛ أسماء التقارير الأصلية فهارس لأجزائها، محتوى الأجزاء الأصلي محفوظ |
| M-02 | إصلاح منفذ؛ CI ناجح ومدمج | `expense_shift_failure.dart` Domain و`expense_shift_messages.dart` Presentation؛ data دون ExpenseKeys؛ اختبار `pos_expense_remote_test.dart` و`expense_submission_test.dart` |
| M-03 | موثق؛ تحقق قاعدة حية غير منفذ | 61 pending، 72 موثق applied test، 74/75 غير مثبت تطبيقهما؛ [سجل الهجرات](../backend/MIGRATION_VERIFICATION_2026-12-28.md) |
| M-04 | تحقق أساس البداية | `main@95bda32444276b50befc8ebddd08215fe89245f8` [CI ناجح](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52297253334) |
| M-05 | مفتوح | اكتمال تدقيق القيود والفترات والمرتجعات والتالف والورديات في 4C |
| R-01 / D-01 | 1A منفذ وCI ناجح ومدمج | 9 data-layer، 4 domain-layer، 104 presentation-data، 14 API client، 17 RPC member، 1 endpoint. لا domain-framework. قائمة دقيقة قابلة للتقليص؛ إصلاح الديون في 4/6A |
| R-02/03/05/06/08/09 | 2A–3C تحضير/تطبيق أولي متحقق | انتظار CI الكامل ودمج كل مرحلة |
| R-04/N-01…05 | مفتوح | المراحل 4A–4C |
| بقية معرفات التدقيق | مفتوح؛ إعادة تحقق مطلوبة | مراحل 5A–7 حسب [الخطة](DEVELOPMENT_FOUNDATION_PLAN.md#3-خريطة-الإصلاح-المتتالية) |

## آخر نقطة توقف

- الفرع منشأ من `95bda32444276b50befc8ebddd08215fe89245f8`. المهارة `ui-ux-pro-max` موجودة فعلاً في المشروع (2.15.0).
- البيئة المحلية لا تحتوي Flutter/Dart؛ يجب أن تثبت GitHub Actions نجاح رأس كل مرحلة. لا تشغيل SQL حي أو تعديل Supabase.
- 0A و1A دُمجا فعلياً؛ شجرة main مطابقة للرأس المختبر. فرع المهمة زومن مع main. الخطوة التالية CI الكامل للدفعة 2A ثم 3A و3B و3C. فروع preflight مستقلة للقراءة والاختبار ولا تُدمج workflows المؤقتة. 1B (التنسيق) مسؤولية المالك وليست blocker.

## نموذج تحديث (يضاف لكل دفعة)

| التاريخ / المرحلة | التغيير ومبرر الأولوية | SHA الاختبار | CI (Analyze + 5/full + gate) | PR ودمج main | متبقٍ/حاجز |
|---|---|---|---|---|---|
| 2026-12-28 / 0A | تأسيس سجل المهمة وإصلاح اعتماد مصروف الوردية | `272ec6d57f444843c8010dcb0a9088e6233217d7` | [52300182778 ناجح](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52300182778) | [#335](https://github.com/AhmadKabawa/my_accounting_software/pull/335) — `9a3a11580fa9bffbf6ca832af3b7e07e94f4e53a`، شجرة main مطابقة | 1A |
| 2026-12-28 / 1A | حارس AST + markers وbaseline وno growth | `3ce98a1946fc1dfaea6dedca9debee498a4ee263` | [52302271258 ناجح](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52302271258) | [#336](https://github.com/AhmadKabawa/my_accounting_software/pull/336) — `f9c1160213b0e40f021a267e2fb3aa67a790e9df`، شجرة main مطابقة | 2A؛ 1B مسؤولية المالك |
| 2026-12-28 / 2A | مهارة عقد البيانات وUI UX Pro Max ودورة منع التكرار | `f1f3f50594e94128c60d2f248653d8f6faf6655e` (preflight) | [52302426065 ناجح](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52302426065)؛ CI كامل معلق | لم يدمج | 3A/3B/3C جاهزة للتحقق الكامل تباعاً |
