# سجل حالة مهمة إصلاح أساس التطوير

**فرع المهمة:** `fix/development-foundation-audit` · [الخطة المتتالية](DEVELOPMENT_FOUNDATION_PLAN.md) · [ملف المالك](AUDIT_CONSOLIDATED_PLAN_2026-12-28.md) · [جرد الملاحظات الموحد](DEVELOPMENT_FOUNDATION_FINDINGS.md).

ابدأ من السطر غير المكتمل الأعلى في الخطة. لكل مرحلة سجل: التطبيق، التحقق، الدمج، commit/CI/PR، العائق أو الخطوة التالية. حدّث السجل على الفرع عند كل نتيجة؛ لا تضع «مدمج» إلا بعد التحقق من main. سجل الحالة ليست قواعد تنفيذ أو baseline.

| مرحلة | حالة التطبيق | التحقق | دمج main | الدليل / المتبقي |
|---|---|---|---|---|
| 0A | منفذ | ناجح كاملاً | نعم — [PR #335](https://github.com/AhmadKabawa/my_accounting_software/pull/335) | استيراد 14 تقريراً (منها ملف المالك)، تقسيم آمن؛ M-02 typed failure وترجمة عند العرض؛ اختبار انحدار؛ [حالة الهجرات](../backend/MIGRATION_VERIFICATION_2026-12-28.md) |
| 1A | منفذ | ناجح كاملاً | نعم — [PR #336](https://github.com/AhmadKabawa/my_accounting_software/pull/336) | [جرد 52301500671](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52301500671): 134 مفتاحاً/149 occurrence؛ guard + منع نمو baseline في CI |
| 1B | خارج نطاق الوكيل — المالك | قياس سابق فقط؛ المالك سيشغّل dart format | لا / غير مطلوب من الوكيل | قرار المالك: تخطّ التنسيق والـformat gate؛ استمر في المشاكل الفعلية |
| 2A | منفذ | ناجح كاملاً — [CI 52304503784](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52304503784) | نعم — [PR #337](https://github.com/AhmadKabawa/my_accounting_software/pull/337) | مهارة screen-data-contract، P1.5 UI UX Pro Max، مراجعة العقود وسجل الأخطاء؛ شجرة main مطابقة |
| 3A | عقد المستند المركب وتجربة مرتجع الشراء | [CI 52333153547 ناجح كاملاً](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52333153547)؛ 28 اختباراً موجهاً محلياً | نعم — [PR #338](https://github.com/AhmadKabawa/my_accounting_software/pull/338) | سقف الفاتورة 2 مقابل مخزون فعلي 1 في اختبار الكيوبت؛ مصفوفة 16 حالة ومسار المرتجع |
| 3B | بطاقات CRUD والقراءة والتفاصيل بستة ملفات | [CI 52335773814 ناجح كاملاً](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52335773814)؛ 9 فحوص وثائق محلياً | نعم — [PR #339](https://github.com/AhmadKabawa/my_accounting_software/pull/339) | الشجرة المدمجة تطابق الرأس المختبر |
| 3C | البطاقات الست المتبقية وفهرس الأنواع العشرة | [CI 52338820334 ناجح كاملاً](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52338820334) | نعم — [PR #340](https://github.com/AhmadKabawa/my_accounting_software/pull/340) | شجرة الدمج مطابقة للرأس المختبر |
| 4A | إصلاحات النطاق منفذة في [PR #341](https://github.com/AhmadKabawa/my_accounting_software/pull/341) | [CI 52340961431 ناجح كاملاً بعد التوقف](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52340961431) | نعم — `de36d87f` | الرأس `fa175d681ec024802024f65fcb217d6afd3a6af2`؛ الدليل والقيود والفترات والمخزون والمرتجعات والتالف وسجل الورديات |
| 4B | عقود POS typed للورديات والكتالوج وطباعة X/Z | [CI 52387036994](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52387036994) ناجح كاملاً | نعم — [#345](https://github.com/AhmadKabawa/my_accounting_software/pull/345) | الشجرة المدمجة تطابق الرأس المختبر؛ 126 مفتاحاً/139 occurrence؛ الطباعة الفعلية منفصلة |
| 4C | عقود المرتجعات والتالف وإعادة المحاولة داخل المحرر | [CI 52389073755](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52389073755) ناجح كاملاً | نعم — `0f3fce57` | [#347](https://github.com/AhmadKabawa/my_accounting_software/pull/347)؛ baseline 118/131 فوق 4B؛ استرداد N-05 عبر الجلسات منفصل |
| 5A | دفعة POS-01/04/10 وPAY-01 وACC-03/04 منفذة؛ بقية البنود مفتوحة | [CI 52392968445](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52392968445) ناجح كاملاً للرأس المحدد | نعم للدفعة — [#348](https://github.com/AhmadKabawa/my_accounting_software/pull/348) `fed5111e` | الرأس `584bb5520eebd800c3fbde38766f4d776c5388ad` فوق 4C. صُححت صياغة معاملات الربط في [325965637](https://github.com/AhmadKabawa/my_accounting_software/commit/325965637)؛ بقية البنود والموافقات أدناه |
| 5B | دفعة retry إغلاق الوردية وأهداف التسعير ودورة المحرر وهوية سجل المتغير منفذة | [CI 52411788852 ناجح كاملاً](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52411788852) | نعم للدفعة فقط — [#350](https://github.com/AhmadKabawa/my_accounting_software/pull/350) `6f72452b` | الرأس المختبر `a0efe27232bfe73f854eacb6903fd334a0ca6043`؛ الشجرة مطابقة. POS-02 وPP-09 وبقية بحث المخزون مفتوحة |
| 5C | صلاحية البنك والتنقل متكاملة مع دمج المالك | [CI 52414030355](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52414030355) ناجح كاملاً | نعم — [#351](https://github.com/AhmadKabawa/my_accounting_software/pull/351) | تحقق تطابق الشجرة؛ قبول JWT الفعلي ضمن 7 |
| 6A | دفعة العقود (69 ملفاً) وFIN-03 lookup وAttributes مدمجة؛ Product Publish مدمج | [CI 52416897082](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52416897082) ناجح كاملاً؛ فحص تحضير FIN-03 ناجح | نعم للدفعة — [#353](https://github.com/AhmadKabawa/my_accounting_software/pull/353) | baseline 94 مفتاحاً/105 occurrence؛ بقية العقود وتدقيقها لم تكتمل |
| 6B | ACC-06 وINV-09 مدمجتان؛ INV-02 وINV-10 وPAY-04 مدمجة | [CI 52419635414](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52419635414) و[52420682289](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52420682289) ناجحان | نعم للدفعتين — [#354](https://github.com/AhmadKabawa/my_accounting_software/pull/354) و[#355](https://github.com/AhmadKabawa/my_accounting_software/pull/355) | [#356](https://github.com/AhmadKabawa/my_accounting_software/pull/356)، [#357](https://github.com/AhmadKabawa/my_accounting_software/pull/357)، [#359](https://github.com/AhmadKabawa/my_accounting_software/pull/359) مدمجة وCI ناجح؛ قياس الأداء والـUX باقٍ |
| 7 | لم يبدأ | — | لا | قبول شامل وإقفال |

## سجل البنود والتقدم

| المعرّف | الحالة | الدليل / القرار |
|---|---|---|
| M-01 | منقول ومقسّم؛ CI ناجح ومدمج | لا زيادة في docs_size_baseline؛ أسماء التقارير الأصلية فهارس لأجزائها، محتوى الأجزاء الأصلي محفوظ |
| M-02 | إصلاح منفذ؛ CI ناجح ومدمج | `expense_shift_failure.dart` Domain و`expense_shift_messages.dart` Presentation؛ data دون ExpenseKeys؛ اختبار `pos_expense_remote_test.dart` و`expense_submission_test.dart` |
| M-03 | موثق؛ تحقق قاعدة حية غير منفذ | حالة الاختبار موثقة في مرشح مزامنة backend؛ لم يدمج بعد؛ [سجل الهجرات](../backend/MIGRATION_VERIFICATION_2026-12-28.md) |
| M-04 | تحقق أساس البداية | `main@95bda32444276b50befc8ebddd08215fe89245f8` [CI ناجح](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52297253334) |
| M-05 | مراجعة الكود والعقود موثقة | نتائج 4C أدناه؛ التحقق الحي وقياس الأحجام معلقان |
| R-01 / D-01 | 1A منفذ وCI ناجح ومدمج | 9 data-layer، 4 domain-layer، 104 presentation-data، 14 API client، 17 RPC member، 1 endpoint. لا domain-framework. قائمة دقيقة قابلة للتقليص؛ إصلاح الديون في 4/6A |
| R-02/03/05/06/08/09 | 2A و3A–3C مدمجة | CI الكامل ناجح لكل PR؛ العقود وفهرس الأنواع العشرة في main |
| R-04/N-03/N-04 | 4A مدمجة | [#341](https://github.com/AhmadKabawa/my_accounting_software/pull/341) |
| N-01/N-02/N-05 | 4B–4C مدمجة؛ الاسترداد عبر الجلسات مفتوح | عقود القراءة والاسترداد حسب نطاق المرحلة |
| بقية معرفات التدقيق | مفتوح؛ إعادة تحقق مطلوبة | مراحل 5A–7 حسب [الخطة](DEVELOPMENT_FOUNDATION_PLAN.md#3-خريطة-الإصلاح-المتتالية) |


## استئناف إصلاح CI — 2026-12-28 (تاريخ المالك)

- أساس العمل الحالي `main@2f2cac541bb9e0b392dfe49516e548972eda0655`؛ #355 مدمج، #356–360 مسودات. اختار المالك main مرجعاً لتطويره الأخير وأوضح أن المطلوب الآن إصلاح CI فقط، وترتيب الدمج لاحقاً. لا دمج main في هذه الدفعة.
- CI القديم بعد تحديث main: [#356/52426842798](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52426842798)، [#357/52426851487](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52426851487)، [#358/52426859678](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52426859678)، [#359/52426871447](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52426871447)، [#360/52426881851](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52426881851): Analyze ناجح، shard 1 ناجح، 0 و2 و3 و4 فاشلة لنفس ست حالات. لا فشل خاص بميزات الدفعات في السجلات المفحوصة.
- السبب توقعات قديمة: Main يجمع Brands تحت Master data، يعرض مجموعتي المنتجات (2) والتسعير (4)، ولا يسجل InventoryOverviewScreen المحذوف من main. صححت ثلاثة ملفات اختبار وسطر جرد الشاشة فقط؛ لم يعدّل كود UI أو الحارس أو تعطّل أي اختبار. اختبار التكافؤ يظل يقارن كل المسارات، واختبار المجموعة يثبت ترتيبها الفعلي. محلياً Flutter 3.38.1: 47 اختباراً موجهاً ناجحاً.
- التصحيح الأول `d9c97de1ba8b956ac69e6309799d8623f3249cba`؛ نقل عبر commits دمج تحافظ على تاريخ كل رأس والفرق المستقل للدفعة. تم تجهيز ACC-08 وAttributes من رأسي الفحص المحفوظين فقط، بفرق 2 و7 ملفات فوق المرحلة السابقة.

| PR | الدفعة | رأس CI الجديد | CI | دمج main |
|---|---|---|---|---|
| [#356](https://github.com/AhmadKabawa/my_accounting_software/pull/356) | INV-02 | `d9c97de1ba8b956ac69e6309799d8623f3249cba` | [52432933038](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52432933038) — ناجح كاملاً | نعم — `b236b5c6` |
| [#357](https://github.com/AhmadKabawa/my_accounting_software/pull/357) | INV-10 | `c78ce83182872891f718b5197092b24b4cec1738` | [52432987033](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52432987033) — ناجح كاملاً | نعم — `e24a752b` |
| [#358](https://github.com/AhmadKabawa/my_accounting_software/pull/358) | FIN-03 | `bc49fb1637a1bab12f7a1e16e8dae230e6b4daa7` | [52433011584](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52433011584) — ناجح كاملاً | نعم — `61a4d5c1` |
| [#359](https://github.com/AhmadKabawa/my_accounting_software/pull/359) | PAY-04 | `2e4f0fe1d67c12db78cd1f70902f7116f30e23c9` | [52433039841](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52433039841) — ناجح كاملاً | نعم — `d8ad4adc` |
| [#360](https://github.com/AhmadKabawa/my_accounting_software/pull/360) | INV-07 | `b45b4da4b3a95ee25e226cc0f3820002a8e40eaf` | [52433060883](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52433060883) — ناجح كاملاً | نعم — `82b96141` |
| [#361](https://github.com/AhmadKabawa/my_accounting_software/pull/361) | ACC-08 | `849dce1d5eedb27b8a7a56a8cd2bbdd109009ecf` | [52433137096](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52433137096) — ناجح كاملاً | نعم — `af4b66b3` |
| [#362](https://github.com/AhmadKabawa/my_accounting_software/pull/362) | Attributes | `45a0f1aa1e9468a95f362b3772dfed01f3758dd9` | [52433166770](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52433166770) — ناجح كاملاً | نعم — `fb6e544a` |

## ترتيب الدمج بعد إذن المالك

1. ابدأ #356 ثم #357 ثم #358 ثم #359 ثم #360 ثم #361 ثم #362. لا تدمج فرعاً قبل السابق. كل رأس جديد سلف للرأس التالي، وتطابق محتوى الدفعات السابقة محفوظ. قبل كل دمج تحقق من الرأس الفعلي والأساس وشجرة merge ref وأن Analyze وChrome و5 shards وCI gate ناجحة على نفس المحتوى؛ إن تحرك main أو تغيرت الشجرة أعد المزامنة والـCI. استخدم merge commit، لا squash أو force-push. لا تعتبر نتيجة CI جارية نجاحاً.
2. ثم ادمج مزامنة الباك إند من `integration/b10-b11-c1-c2-d1@2b94aab103455858d3746ea7a9257b6e8629a6cc` (docs `8532dc14`، code `59dd4f3c`، tests `2b94aab1`)، [CI 52427505255](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52427505255) ناجح على الأساس القديم فقط. أنشئ مرشح تكامل من main بعد #362، ادمج الفرق الثلاثي مع الحفاظ على طبقات Domain وscope وPAY-04 وINV-07، ولا تعكس تطويرات المالك. فحص merge-tree أثبت 11 تعارضاً في BACKEND_REQUESTS، payroll_remote وpayroll_list_cubit، revaluation_remote/list cubit، transfer_repository، employees_repository_impl، return_repository وثلاثة اختبارات transfer/employees/return. يلزم حل دلالي واختبار موجه وCI كامل ثم PR مستقل. لا تعاد الترحيلات ولا تعدّل القاعدة.
3. أخيراً زامن فرع المهمة وادمج سجل الحالة بعد مراجعة الفرق فقط؛ لا تدمج فروع preflight التاريخية كأشجار مستقلة. أُعيد فصل السجل التاريخي إلى أجزاء أقل من 150 سطراً حتى لا يفشل حارس أحجام الوثائق.

## المتبقي في الخطة (لا إغلاق مبكر)

| المرحلة | الباقي بعد دفعات CI | تبعية / موافقة |
|---|---|---|
| 1B | تنسيق Dart | المالك فقط |
| 4C | N-05 استرداد معرف المسودة عبر الجلسات | عقد اكتشاف واسترداد معتمد، اختبار idempotency |
| 5A | INV-03/04/07 وW-01 وACC-08 وHR-01/02/03 وPAY-02/03 وPOS-09؛ INV-07 وACC-08 guard جزئي فقط؛ ذرية الموظف موجودة في مرشح مزامنة backend | REST/JWT/RLS وصلاحيات المستودعات وحدود التسوية؛ تغيير عقود الكتابة يحتاج موافقة |
| 5B | POS-02، PP-09، INV-01/05 | بحث خادمي قبل pagination، عقد المفضلة ورمز الطرف وlookup |
| 5C | تدقيق أدوار JWT الفعلية | القبول في 7 |
| 6A | FIN-03 وAttributes مدمجان (#358 و#362)؛ جرد بقية baseline للطبقات FIN-03/04 وPO-INV-05/06 وORG-05 وPP-03/04/05 وCAT-03/PP-06/08 | مراجعة كل مخالفة دون استثناءات |
| 6B | بعد INV-02/10 وPAY-04، بقية W/POS/ACC/INV/HR/PAY/PP/FIN-UX/CAT | قياس الطلبات وbytes/time، responsive/RTL/dark على بيانات معتمدة |
| 7 | قبول كامل المنتج والسعر والشراء والمخزون والبيع والمرتجع والمصروف والقيد والوردية | طباعة فعلية، JWT/RLS وبيئة اختبار معتمدة |

- طلبات B-37 وB-61 وB-74 وACC-01/02/03 مفتوحة؛ 13/14 و62 غير مطبقة. النشر الحي، اختبار PostgREST/JWT والأجهزة، وتغيير عقود المال خارج الموافقة الحالية. لا إغلاق لمجرد CI أخضر.
- مهارة `ui-ux-pro-max` مثبتة في [.agents/skills/ui-ux-pro-max](../../.agents/skills/ui-ux-pro-max/SKILL.md) الإصدار 2.15.0؛ لم نعد تصميم أي شاشة في إصلاح CI.

## السجل التاريخي الكامل

- [الجزء الأول: نقاط الاستئناف والدفعات حتى 5B](DEVELOPMENT_FOUNDATION_HISTORY_01.md).
- [الجزء الثاني: دمج 5B–INV-09 والتحضير حتى تغير main](DEVELOPMENT_FOUNDATION_HISTORY_02.md).

## نقطة استئناف مؤكدة — 2026-12-29

- تحقق من GitHub: #356–362 جميعها مدمجة (الأدلة في الجدول أعلاه)، وCI لكل رأس ناجح. `main@fb6e544ae8c29bf95fb4c257872bcbb98e5ec2cf` [CI 52488138107](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52488138107) ناجح.
- INV-07 وACC-08 حارسا نطاق فقط، لا إغلاق شامل. FIN-03 lookup وAttributes إصلاح معماري جزئي. لا تعتبر الدفعات إغلاقاً للخطة.
- #363 مسودة مستقلة للتحقق الخلفي، و#364 مسودة تطوير المالك؛ لا تدمج أو تغيرهما. المزامنة القديمة ليست صالحة للدمج دون حل دلالي وموافقة عقود الكتابة.
- الجرد الموحد محفوظ في [DEVELOPMENT_FOUNDATION_FINDINGS.md](DEVELOPMENT_FOUNDATION_FINDINGS.md)، مع فصل معرفات PP/PO-INV وتغطية التقارير وأجزائها. لا يدعي قبول كل شاشة.
- 6A: [PR #365](https://github.com/AhmadKabawa/my_accounting_software/pull/365) على أحدث main، رأس `8ccaa8465830b799ccba7e4fab91b66b2ebf7dfa`، فصل 4 مفاتيح أخطاء Product Publish إلى Domain مع نفس IDs والنصوص وFailure والعقد؛ baseline 92→91 مفتاحاً، اختبار انحدار جديد (منع الكتابة عند عدم الجاهزية، stale/ambiguous، registry). رفع ومراجعة diff؛ [CI 52532333047](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52532333047) ناجح كاملاً: Analyze وحارس shrink وChrome والأجزاء الخمسة وبوابة CI. **مدمج** في `main@712710ad3888c47287e07c576cc309a30b43b034`؛ شجرة main `738f698cbe847acd8e8af0fdd25a3e27e4450e45` تطابق الرأس المختبر. لا تنسيق أو تعديل قاعدة حية أو عقد كتابة.
- قرار المالك 2026-12-29: حافظ دائماً على مسارين مستقلين فقط بالتوازي عند وجود عمل آمن؛ أعد ملء المسار المنتهي أو المحجوب فوراً؛ أثناء CI لأحدهما جهّز الآخر، وادمج كل دفعة ناجحة فوراً بالتسلسل على أحدث main، ثم زامن المسار المتبقي وأعد CI إذا لزم. لا دمج متزامن أو قفز على التبعيات. وحدّث سجل كل PR/CI/SHA.
- المسار الثاني: POS-07/W-02، ثبت أن البحث يمحو البطاقات قبل debounce وطلب الخادم؛ فرع `audit-stage/development-foundation-pos-catalog-refresh` منشأ من `main@712710ad3888c47287e07c576cc309a30b43b034`؛ [PR #367](https://github.com/AhmadKabawa/my_accounting_software/pull/367) رأس `0aa3a181540612f2c75d190f6dcbf7764a3e34bf`، خمسة ملفات (4 عرض POS واختبار انحدار جديد). احتفاظ بالبطاقات السابقة أثناء الاستبدال مع تعطيل تفاعلها وإظهار التحميل؛ تجاهل الردود القديمة، إزالة القديمة عند الفشل وإعادة المحاولة، منع ازدواج pagination، مفتاح session. [CI 52534635282](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52534635282) ناجح كاملاً: Analyze وChrome والأجزاء الخمسة وبوابة CI؛ **مدمج** في `main@d6abde36d27d33470703a594e8ebeea662a29213`، وشجرة الدمج `81c6123ddf97153fb248e68f94c621f6c76406d5` تطابق الرأس المختبر. N-05 وكتابات المال والمخزون المحجوبة موثقة.

- المساران النشطان بعد #367: PP-12 إعادة تحميل ثلاثة exact-counts عند اختيار active/all/inactive رغم تطابق استعلام الإحصاء؛ فرع `audit-stage/development-foundation-party-summary-refresh` فوق main الحالي؛ [PR #368](https://github.com/AhmadKabawa/my_accounting_software/pull/368)، رأس `9ed5daa003e65b03936e8cfe680a21cc4afc684f`؛ إعادة استعمال العد المكتمل فقط لنطاق/استعلام مطابق، مع 4 اختبارات؛ [CI 52537476145](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52537476145) queued، غير مدمج. ACC-07: تأكد أن retry لكل فشل balances/currency يعيد 7 قراءات كاملة؛ فرع `audit/acc-07-display-retry` فوق `main@d6abde36`، [PR #369](https://github.com/AhmadKabawa/my_accounting_software/pull/369)، رأس `7d90076b8958f474be5ff347ac220520882737a2`؛ إصلاح قراءة جزئية يحفظ الشجرة والحالة ويمنع ردوداً متقادمة، 5 اختبارات جديدة؛ [CI 52537760260](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52537760260) queued، غير مدمج. ACC-05 يظل مفتوحاً (عقود الكتابة/الربط مستقلة). دون تغييرات مالية. المتابعة بعد ساعة و20 دقيقة مجدولة بطلب المالك.

## تحقق مباشر بعد دمج المالك #370 — 2026-12-29

- تحققت من GitHub من 24 PR تابعاً للمهمة (#335–341، #345، #347، #348، #350، #351، #353–362، #365، #367): جميعها مدمجة وCI Flutter ناجح على الرأس الفعلي لكل PR. أحدث main `65409c13d35a9bc02f31dea8f14926e5293d76c0` بعد دمج المالك #370؛ [CI main 52574181664](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52574181664) ناجح. #366 و#370 أعمال المالك مدمجة بالفعل؛ لم نعدلها أو ندمجها.
- PP-12 [#368](https://github.com/AhmadKabawa/my_accounting_software/pull/368): الرأس السابق `91ead40cb9256a9c1a338a5c06928e4cc8687ff0` اجتاز [CI 52542814888](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52542814888)، لكن main تقدم بدمج #370 (20 ملفاً مستقلاً عن الخمسة في PR). مزامنة تحفظ تاريخ الطرفين، لا force: رأس `03ceac55426978895447614becb9581b273f9261` وشجرة `66452d55f252b2d9f4eec496da07fbfc8f5453b7`؛ [CI 52585329661](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52585329661) جارٍ على الرأس الجديد؛ الفرق خمسة ملفات مستقلة، شجرة merge ref مطابقة للرأس. **غير مدمج** حتى نجاح جميع البوابات على الأساس الحالي.
- ACC-07 [#369](https://github.com/AhmadKabawa/my_accounting_software/pull/369): [CI 52537760260](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52537760260) فشل Analyze فقط (unused import في test/features/accounting/accounting_display_retry_test.dart)، نجحت الأجزاء الخمسة. حُذف الاستيراد غير المستخدم فقط؛ زُومن مع main الحالي دون تعارض (9 ملفات مستقلة، 8 blobs دون تغيير). رأس `de4d9fb31d2cc864e114da2a3c21096e37dfce25` وشجرة `2390aec73ef92024430a1fc6369f9baccbd94ddc` تطابق merge ref. [CI 52585388181](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52585388181) جارٍ؛ **غير مدمج**.
- المساران ممتلئان؛ عند نجاح أول رأس بكامل البوابات تحقق من main ورأس PR وشجرة الدمج ثانية، ادمج بالتتابع، زامن الآخر، وابدأ بنداً مستقلاً جديداً. ACC-05 لا يزال مفتوحاً؛ N-05 وكتابات المال/المخزون وJWT/RLS والطباعة الفعلية والقبول الشامل محجوبة وفق الجدول؛ لا اختبار محلي أو تنسيق أو قاعدة حية في هذه الجولة.

- تحديث CI المباشر: نجح **Analyze وحارس تناقص baseline** في CI 52585329661 و52585388181 على الرأسين الجديدين؛ Chrome والأجزاء الخمسة وبوابة CI لم تكتمل بعد. متابعة واحدة مجدولة بعد 7 دقائق (2026-12-29 18:34:11 UTC)؛ المؤقتات السابقة منتهية. لا دمج قبل اكتمال البوابات. عند فراغ مسار، مرشح 6A مستقل مثبت في baseline: `pricing_draft_validator.dart` و`pricing_failures.dart` يستوردان `PricingKeys` من Presentation؛ فصل مفاتيح الخطأ فقط بعد قراءة كل المستهلكين، دون تعديل شروط التسعير أو كتابة المال أو معرفات الترجمة. لا تنفيذ ثالث قبل فراغ مسار.

## استئناف الدمج بعد نجاح CI — 2026-12-29

- PP-12 [#368](https://github.com/AhmadKabawa/my_accounting_software/pull/368) **مدمج** في `main@36a18e8fb42b620303db8ea17d40005304866b1a`؛ [CI 52585329661](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52585329661) ناجح على الرأس `03ceac55426978895447614becb9581b273f9261`: Analyze وChrome والأجزاء الخمسة وبوابة CI ناجحة. شجرة main `66452d55f252b2d9f4eec496da07fbfc8f5453b7` تطابق الرأس وشجرة merge ref. تحقق مباشر من 24 PR سابقاً وCI رؤوسها أيضاً؛ الإجمالي 25 PR للمهمة مدمجة.
- ACC-07 [#369](https://github.com/AhmadKabawa/my_accounting_software/pull/369): [CI 52585388181](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52585388181) نجح بكامل البوابات على الرأس السابق، لكنه لم يعد صالحاً للدمج بعد #368. زُومن دون تعارض/force؛ تسعة blobs بقيت مطابقة، الرأس `369491a70ce21244aaf27622c1c498d769676bae` والشجرة `2b538402736010e624b5086687bb0649bdfbb01b`؛ [CI 52587462470](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52587462470) queued؛ merge ref يطابق الرأس والأساس الجديد. **غير مدمج**.
- المسار المتاح: 6A PP-03/04/05 فصل اعتماد validator/failures في Domain على PricingKeys في Presentation. فحص المستهلكين وإبقاء النصوص والمعرفات وقواعد البيانات/التحقق بلا تغيير، اختبار انحدار وحذف التجاوزين فقط من baseline. العمل على فرع مستقل فوق main الجديد؛ لا دمج قبل CI. لا تغيير لقواعد كتابة المال، ولا قاعدة حية، ولا تنسيق.

- 6A [#372](https://github.com/AhmadKabawa/my_accounting_software/pull/372) رفع على الفرع `audit-stage/development-foundation-pricing-failure-keys` فوق main@36a18e8f؛ رأس `546b5a7e1df237b3156dcf2bf861f1def8a170c3`، شجرة `1147010553ce6c09436920a38c8ced931a52b6af` تطابق merge ref. [CI 52587780825](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52587780825) queued، **غير مدمج**. 11 ملفاً: نقل 4 مفاتيح خطأ/تحقق إلى Domain دون تغيير المعرفات والنصوص أو شروط التحقق أو Failure، 3 اختبارات انحدار؛ baseline المرشح 91→89 مفتاحاً / 102→100 occurrences، آخر تجاوزين Domain→Presentation المسجلين. لا تغيير في عقود كتابة التسعير أو التطبيق الحي؛ CI هو التحقق التنفيذي المتبقي.
- تحقق مباشر: #369/52587462470 نجح Analyze وChrome وحارس تناقص baseline، خمسة shards قيد التشغيل؛ #372/52587780825 queued. لا تفتح مساراً ثالثاً؛ عند نجاح أحدهما ادمجه بعد تأكيد main والرأس والشجرة ثم زامن المتبقي وابدأ بنداً مستقلاً.

## استئناف الدمج الثاني — 2026-12-29

- ACC-07 [#369](https://github.com/AhmadKabawa/my_accounting_software/pull/369) **مدمج** في `main@44ae8cef60a285eeca26c1bdf9f00ed7a002b725`؛ [CI 52587462470](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52587462470) ناجح على الرأس `369491a70ce21244aaf27622c1c498d769676bae`: Analyze/Chrome والأجزاء الخمسة وبوابة CI ناجحة. شجرة main `2b538402736010e624b5086687bb0649bdfbb01b` تطابق الرأس وشجرة merge ref. الإجمالي 26 PR للمهمة مدمجة؛ ACC-05 لا يزال مفتوحاً.
- 6A [#372](https://github.com/AhmadKabawa/my_accounting_software/pull/372): Analyze وChrome وحارس تناقص baseline نجحوا في [CI 52587780825](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52587780825) على الرأس السابق، لكن main تغير. زُومن دون تعارض/force؛ 11 blob بقيت مطابقة. رأس `7fce1f3894ce9a1dcb9ca969166ae5318197cc41` وشجرة `f2573a390aa4ba22abd5b65ceead4a1a686310af`؛ [CI 52589830691](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52589830691) pending، merge ref مطابق. **غير مدمج** حتى النجاح على الرأس الجديد.
- المسار المتاح: 6A إزالة ثلاث مخالفات onboarding (model عرض ثابت يحوي مفاتيح الترجمة والصور ضمن Data ويستورد في Cubit/Page) بنقل الملكية إلى Presentation وإبقاء سلوك الحالة/الترجمة/الأصول، من أحدث main وعلى فرع مستقل. لا إعادة تصميم للشاشة ولا تغيير إعدادات/مصادقة ولا تنسيق. #372 ودفعة onboarding مستقلتان دلالياً؛ ملف baseline المشترك يُدمج لاحقاً بحذف الإدخالات المتقاعدة فقط.
