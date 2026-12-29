# سجل حالة مهمة إصلاح أساس التطوير

**فرع المهمة:** `fix/development-foundation-audit` · [الخطة المتتالية](DEVELOPMENT_FOUNDATION_PLAN.md) · [ملف المالك](AUDIT_CONSOLIDATED_PLAN_2026-12-28.md).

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
| 6A | دفعة العقود (69 ملفاً) مدمجة؛ FIN-03 تحضير إضافي | [CI 52416897082](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52416897082) ناجح كاملاً؛ فحص تحضير FIN-03 ناجح | نعم للدفعة — [#353](https://github.com/AhmadKabawa/my_accounting_software/pull/353) | baseline 94 مفتاحاً/105 occurrence؛ بقية العقود وتدقيقها لم تكتمل |
| 6B | ACC-06 وINV-09 مدمجتان؛ INV-02 وINV-10 وPAY-04 قيد التحقق | [CI 52419635414](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52419635414) و[52420682289](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52420682289) ناجحان | نعم للدفعتين — [#354](https://github.com/AhmadKabawa/my_accounting_software/pull/354) و[#355](https://github.com/AhmadKabawa/my_accounting_software/pull/355) | [#356](https://github.com/AhmadKabawa/my_accounting_software/pull/356) مسودة؛ قياس الأداء والـUX باقٍ |
| 7 | لم يبدأ | — | لا | قبول شامل وإقفال |

## سجل البنود والتقدم

| المعرّف | الحالة | الدليل / القرار |
|---|---|---|
| M-01 | منقول ومقسّم؛ CI ناجح ومدمج | لا زيادة في docs_size_baseline؛ أسماء التقارير الأصلية فهارس لأجزائها، محتوى الأجزاء الأصلي محفوظ |
| M-02 | إصلاح منفذ؛ CI ناجح ومدمج | `expense_shift_failure.dart` Domain و`expense_shift_messages.dart` Presentation؛ data دون ExpenseKeys؛ اختبار `pos_expense_remote_test.dart` و`expense_submission_test.dart` |
| M-03 | موثق؛ تحقق قاعدة حية غير منفذ | 61 pending، 72 موثق applied test، 74/75 غير مثبت تطبيقهما؛ [سجل الهجرات](../backend/MIGRATION_VERIFICATION_2026-12-28.md) |
| M-04 | تحقق أساس البداية | `main@95bda32444276b50befc8ebddd08215fe89245f8` [CI ناجح](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52297253334) |
| M-05 | مراجعة الكود والعقود موثقة | نتائج 4C أدناه؛ التحقق الحي وقياس الأحجام معلقان |
| R-01 / D-01 | 1A منفذ وCI ناجح ومدمج | 9 data-layer، 4 domain-layer، 104 presentation-data، 14 API client، 17 RPC member، 1 endpoint. لا domain-framework. قائمة دقيقة قابلة للتقليص؛ إصلاح الديون في 4/6A |
| R-02/03/05/06/08/09 | 2A و3A–3C مدمجة | CI الكامل ناجح لكل PR؛ العقود وفهرس الأنواع العشرة في main |
| R-04/N-03/N-04 | 4A مدمجة | [#341](https://github.com/AhmadKabawa/my_accounting_software/pull/341) |
| N-01/N-02/N-05 | 4B–4C قيد الاستئناف | عقود القراءة والاسترداد حسب نطاق المرحلة |
| بقية معرفات التدقيق | مفتوح؛ إعادة تحقق مطلوبة | مراحل 5A–7 حسب [الخطة](DEVELOPMENT_FOUNDATION_PLAN.md#3-خريطة-الإصلاح-المتتالية) |

## آخر نقطة استئناف

- 4B مدمجة في `main@3fe36f4825fe5031ca8e0e4122091c93a19ee660` من الرأس `ddc2fcebc8815c3fe5d33d89e295af311269b061` والأساس `b22c81b17c68c6b4e9c9f38dc7bc61f25b5e9fa4`. تطابقت شجرة GitHub قبل وبعد الدمج مع الرأس المختبر `3921496280b488a62191ba0ec547ebb9f13f4eb5`. نجح Analyze وChrome والأجزاء الخمسة والبوابة في [CI PR](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52387036994). [CI main](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52388967962) ناجح كاملاً.
- 4C مرفوعة في [#347](https://github.com/AhmadKabawa/my_accounting_software/pull/347) على `4bfc9825cfc1a2a19e958af12de1df026bbae979` وفوق 4B المدمجة. الفرق 22 ملفاً مطابق لدفعة التحضير [e6191fe31](https://github.com/AhmadKabawa/my_accounting_software/commit/e6191fe31)، وفيه D1 وB11؛ إعادة احتساب baseline تثبت تقاعد ثماني مخالفات بالضبط. [CI 52389073755](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52389073755) جارٍ.
- رُفع تكييف الدفعات المستقلة على #344 في [5A](https://github.com/AhmadKabawa/my_accounting_software/tree/audit-preflight/development-foundation-5a-on-344) و[5B](https://github.com/AhmadKabawa/my_accounting_software/tree/audit-preflight/development-foundation-5b-on-344) و[5C](https://github.com/AhmadKabawa/my_accounting_software/tree/audit-preflight/development-foundation-5c-on-344). تشمل 5A إصلاح fallback الرواتب عند غياب RPC تحديداً. رؤوس الفحص بانتظار إعادة المقارنة وCI وفق الترتيب.

- أساس الاستئناف الحالي `main@b22c81b17c68c6b4e9c9f38dc7bc61f25b5e9fa4` بعد [#344](https://github.com/AhmadKabawa/my_accounting_software/pull/344). يجمع B10 وB11 وC1 ([#343](https://github.com/AhmadKabawa/my_accounting_software/pull/343)) وC2 ([#342](https://github.com/AhmadKabawa/my_accounting_software/pull/342)) وD1 فوق 4A. [CI 52376679714](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52376679714) ناجح. زومن فرع التدقيق، والخطوة التالية تكييف 4B على هذا الأساس مع حفظ طباعة X/Z والتحصيل ومسار التقارير.

- دُمجت 3C في `main@40df6f90c0bc2eb511ed46670fd413874cefc4c4`؛ تحققنا من عدم وجود فرق ملفات عن الرأس المختبر. افتُتح [PR #341](https://github.com/AhmadKabawa/my_accounting_software/pull/341) للمرحلة 4A، ورأسه `fa175d681ec024802024f65fcb217d6afd3a6af2`. تم دمج 4A لاحقاً في `main@de36d87f05ef413450b7ce104b69eea19704c42b` بعد نجاح [CI الكامل للرأس](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52340961431). تحققنا من عدم وجود فرق ملفات عن الرأس المختبر. عند استئناف العمل: زامن فرع المهمة مع main مع الحفاظ على هذا السجل، ثم ابدأ 4B. لا تعد دمج 3C أو 4A.

### تحقق عقود 4C (M-05)

- ACC-02: يبدأ `AccountingRepositoryImpl.load` سبعة طلبات تشمل الحسابات والربط والأرصدة وعملة الأساس وثلاثة عدادات. زمن التحميل وحجم البيانات الفعليان معلقان للقياس في 6B.
- ACC-03: تعدل `AccountingRemote.save` الحساب بشرط المعرّف فقط. تحقق النموذج السابق للكتابة لا يجعل المقارنة ذرية. أُصلح شرط التزامن في فرع 5A عبر عمود النسخة الموجود؛ التأكيد التشغيلي مؤجل.
- PUR-04: يبقى عقد الخصومات والاسترداد النقدي قيد الاعتماد وفق [ملاحظات 61](../backend/pending_migrations/61_purchase_return_backend_requests.md). في N-05 تختبر 4C إعادة المحاولة في المحرر نفسه بعد فقد الرد. الاسترداد عبر الجلسات دون معرف مسودة يحتاج عقداً منفصلاً.
- INV-04: عرض إعادة الطلب معرّف في [هجرة 56](../backend/pending_migrations/56_reorder_levels.md)، مع نشر وتحقق REST/JWT غير مثبتين. اعتماد Data على مفاتيح Transfer/Count في Presentation دين طبقات مستقل.
- سجل الورديات: تحقق GitHub من تماثل لقطة X الأصلية بعد إعادة التحقق ومن رفض عرض أرصدة الكاشير الخفي في [4B](https://github.com/AhmadKabawa/my_accounting_software/pull/345). الطباعة الفعلية وJWT في البيئة الحية غير مختبرين.

### دفعات مستقلة قيد الفحص

- 5B / PP-02: إصلاح الربط بين مفاتيح تحميل خيارات الأنواع وأسماء الحقول، وعرض منتقيات الأنواع المختارة مع حفظ الأهداف ونبذ الردود القديمة. [7dadc5de2](https://github.com/AhmadKabawa/my_accounting_software/commit/7dadc5de2) و[فحص GitHub الموجّه 52388025932](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52388025932). موجز UX: اختيار النوع ثم الهدف في محرر القاعدة الحالي، وتبقى شرائح الأهداف مرئية عند إخفاء المنتقي حتى يحذفها المستخدم صراحة.
- 5A: INV-03/04 وW-01 يحتاجان اعتماد تنفيذ سياسة قاعدة البيانات والتحقق من البيئة. HR-01/02/03 يحتاج عقد كتابة ذري مع استرداد طلب الموظف. PAY-02/03 ينتظران عقد استرداد حركة الرواتب وأثرها المحاسبي. ACC-04/08 وINV-07 قيد المراجعة؛ POS-09 يتطلب JWT وأجهزة في بيئة معتمدة.
- 5B / PP-01 وINV-01: تستخدم قاعدة التسعير الآن دورة EntityEditor للقائمة والمسار المباشر وتحدّث حالة منع الحفظ عند تغير الصلاحية. سجل المخزون يطلب هوية المتغير الحالي فقط؛ بحث الأرصدة والتحويل والجرد ما زال قيد المراجعة.
- 5B / POS-02 وPP-09: عقد `pos_catalog_products` يقيّد النتائج بعد البحث والترتيب ويفتقر لمعامل معرّفات المفضلة، وعقد `pos_product_variants` لا يحمل حقول صف المنتج أو ترتيب الكتالوج. رمز العميل/المورد اختياري وفريد في `save_party_role` ولا يوجد مخصّص رمز فيه. اعتماد توسعة عقد الخادم منفصل لإتمام هذين البندين.

### فروع العمل المرفوعة أثناء CI لمرحلة 3A

| المرحلة | الرأس المرفوع | حالة التحقق |
|---|---|---|
| 3B | [411738aa4](https://github.com/AhmadKabawa/my_accounting_software/commit/411738aa4) | ستة ملفات؛ الفهرس مؤجل إلى 3C |
| 3C | [f1fd002ec](https://github.com/AhmadKabawa/my_accounting_software/commit/f1fd002ec) | ست بطاقات وروابطها وفهرس الأنواع العشرة |
| 4A | [6d8d9972e](https://github.com/AhmadKabawa/my_accounting_software/commit/6d8d9972e) | عُزلت طلبات النطاق في القوائم والتفاصيل، مع استمرار تجربة المسودة عبر فشل تحقق مؤقت. نجحت الفحوص المحلية المذكورة أعلاه |
| 4B | [b9ee2b81a](https://github.com/AhmadKabawa/my_accounting_software/commit/b9ee2b81a) | عقود الورديات وحقنها في المسارات، ونقل كتالوج POS إلى projections typed. نجح 25 اختباراً محلياً مع حارس الطبقات؛ 126 مفتاحاً/139 occurrence |
| 4C | [d0849cfb2](https://github.com/AhmadKabawa/my_accounting_software/commit/d0849cfb2) | تركيب عقود المرتجع والتالف فوق 4A/4B المحضرتين. استعمل فرق هذا الرأس عن `b9ee2b81a` كاملاً عند النقل؛ الرأس الوسيط `5dacc6068` مسودة دمج مصححة في الرأس الأخير. baseline مدمج تجريبياً 126/139 → 118/131؛ يعاد احتسابه بعد دمج 4B. تدقيق M-05 وtimeout/reopen مفتوحان |

هذه رؤوس فحص بانتظار إعادة المقارنة مع main والـCI الكامل قبل دمج مراحلها. Flutter 3.38.1 وDart 3.10.0 متاحان الآن محلياً، وبدأ الفحص الموجّه لـ3A.

## نقطة التوقف السابقة — بطلب المالك

- `main@366b50e2a5d6a66528a1a7ef247501cced43d6e7` يحتوي 0A و1A و2A. تحققنا من شجرة الدمج `7b990e0dd55af36bf80f79fd13f2ab8b3cd906e5` المطابقة لرأس #337 المختبر. فرع المهمة زومن مع main ثم أضيف **هذا السجل فقط**. لا PR جديد للمرحلة التالية قبل استئناف المالك.
- الخطوة التالية **3A**: انقل تغييرات المستند المركب وpilot من SHA الفحص، وقارنها مع أحدث main، ثم PR وCI كامل. لا تخلطها مع بقية الدفعات. 3B ثم 3C؛ اقرأ العقود والـAGENTS والمهارات قبل التغيير.
- المهارة `ui-ux-pro-max` موجودة فعلاً في المشروع (2.15.0). لا تنسيق من الوكيل؛ `dart format` مسؤولية المالك، ولا format gate جديد؛ لا توقف الإصلاح بسببه.
- البيئة المحلية لا تحتوي Flutter/Dart؛ يجب أن تثبت GitHub Actions نجاح رأس كل مرحلة. لا تشغيل SQL حي أو تعديل Supabase؛ الموافقة المنفصلة لازمة للـbackend الفعلي أو APIs جديدة لـCore أو تغيير عقد/ملكية بيانات مالية.
- استمر بالتحضير المستقل أثناء CI، ولا تغيّر رأس PR الجاري. تحقق من base/head وكل Analyze/Chrome + الأجزاء الخمسة وCI gate؛ ادمج فقط بعد النجاح، ثم تحقق من main وزامِن الفرع وسجّل الدليل.

### تسليم فروع الفحص (متوفرة في GitHub؛ ليست مدمجة)

كل اسم أدناه يضاف بعد `audit-preflight/development-foundation-`. هذه الفروع تحتوي workflows مؤقتة للقراءة والاختبار فقط. **انقل تغييرات الملفات المقصودة لا كامل شجرة الفرع أو الـworkflow ولا تستبدل سجل الحالة الحالي**. افحص diff بالنسبة للـparent المكتوب؛ لا تعتمد نجاح preflight كبديل عن CI الكامل على main.

| المرحلة / الفرع | الرأس الموثق (SHA) | الاختبار الناجح / ما ينقل |
|---|---|---|
| 3A / composite | `5906f63573722cf2c57dea8ad2eeae3bf8040fec` | [52302860774](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52302860774)؛ diff من `f1f3f50594e94128c60d2f248653d8f6faf6655e`؛ بطاقة composite + recipe + return_editor_fields + layout test |
| 3B/3C / templates | `a4d3a72c713ed23d5db4402d48ce68da02a5baaf` | [52304092102](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52304092102)؛ diff بعد composite؛ 9 بطاقات وفهرس الأنواع العشرة؛ قسم حسب 3B/3C مع عدم كسر الروابط |
| 4A / return-scope | `28a6b0f8c4e0b9a0ba79a6954c798ab742182701` | [52303532685](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52303532685)؛ diff بعد composite؛ نطاق مسودة المرتجع، view split، scope test |
| 4A / ledger-scope | `8c19ccec2ef3bbdb50327e743c28ab7a377cffc4` | [52304598809](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52304598809)؛ diff بعد return-scope؛ period lookup key وطلب واحد للنطاق المكافئ، test. بقية key/reload للقوائم مهمة مفتوحة |
| 4B / pos-reads | `2b4c331e06a784770f7e1c8419097597b49803e7` | [52305101438](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52305101438)؛ diff بعد templates؛ contract Data/Domain typed shift reads؛ baseline 134/149 → 127/140 |
| 4C / return-contracts | `1706d5ccaf45a5080d8ec658b23763025ca4a491` | [52306285056](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52306285056)؛ diff من `ed9406acde6e189e7bf7691e85a1a27e433a8a21` يشمل 4A المرتجع ودفعة العقود، لا تعيد تطبيق split أو تمحُ 3A. أصلح فشل التحليل بنقل damagedWarehouses إلى Domain؛ baseline منفصل 134/149 → 126/141. |

**عند 4C:** أعد احتساب baseline من main بعد 4B؛ احذف فقط المخالفات الثماني التي أصلحتها 4C، ولا تستبدله بنسخة الفرع المتفرع من 2A (تعيد مخالفات 4B). التوقع إن لم يتغير main: 119 مفتاحاً/132 occurrence؛ اختبر الحارس الفعلي. لا ادعاء حل timeout/reopen عبر إغلاق التطبيق أو ترحيل قاعدة حية.

**5A وما بعدها:** فشل اختبارا POS-01 وPOS-04 على الأساس قبل الإصلاح، ثم نجحا مع 12 اختباراً للوردية والكاشير والتنقل في [فرع الفحص](https://github.com/AhmadKabawa/my_accounting_software/tree/audit-preflight/development-foundation-resume-5a-pos). تعاد مراجعة الدمج بعد 4C. بقية الأمان والمال والوظائف خاضعة للخطة والموافقات.

## نموذج تحديث (يضاف لكل دفعة)

| التاريخ / المرحلة | التغيير ومبرر الأولوية | SHA الاختبار | CI (Analyze + 5/full + gate) | PR ودمج main | متبقٍ/حاجز |
|---|---|---|---|---|---|
| 2026-12-28 / 0A | تأسيس سجل المهمة وإصلاح اعتماد مصروف الوردية | `272ec6d57f444843c8010dcb0a9088e6233217d7` | [52300182778 ناجح](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52300182778) | [#335](https://github.com/AhmadKabawa/my_accounting_software/pull/335) — `9a3a11580fa9bffbf6ca832af3b7e07e94f4e53a`، شجرة main مطابقة | 1A |
| 2026-12-28 / 1A | حارس AST + markers وbaseline وno growth | `3ce98a1946fc1dfaea6dedca9debee498a4ee263` | [52302271258 ناجح](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52302271258) | [#336](https://github.com/AhmadKabawa/my_accounting_software/pull/336) — `f9c1160213b0e40f021a267e2fb3aa67a790e9df`، شجرة main مطابقة | 2A؛ 1B مسؤولية المالك |
| 2026-12-28 / 2A | مهارة عقد البيانات وUI UX Pro Max ودورة منع التكرار | `ed9406acde6e189e7bf7691e85a1a27e433a8a21` | [52304503784 ناجح](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52304503784) — Analyze و5/full وgate | [#337](https://github.com/AhmadKabawa/my_accounting_software/pull/337) — `366b50e2a5d6a66528a1a7ef247501cced43d6e7`، شجرة main مطابقة | استئناف 3A؛ باقي الفروع في جدول التسليم |
| 2026-12-28 / 3A | عقد المركب وظهور سقف الإرجاع بجوار الكمية | `c651a1911de1e5f856b2d99d9e56e34a6b589e86` | [52333153547 ناجح](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52333153547) — Analyze/Chrome و5 أجزاء والبوابة | [#338](https://github.com/AhmadKabawa/my_accounting_software/pull/338) — `75be60347363bd1057e935624d2e26c14ad196f5`، الشجرة مطابقة | 3B؛ لم يُختبر جهاز حقيقي أو تكبير النص أو RLS حي |
| 2026-12-28 / 3B | عقود CRUD والقراءة والتفاصيل | `d6f7ef073a28b4dd773ff481e2ab1c62565fba80` | [52335773814 ناجح](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52335773814) — Analyze/Chrome و5 أجزاء والبوابة | [#339](https://github.com/AhmadKabawa/my_accounting_software/pull/339) — `c30eab9411117dbffeff5cf155073dbd7ce18357`، الشجرة مطابقة | 3C |
| 2026-12-28 / 3C | استكمال البطاقات الست وفهرس الأنواع العشرة | `4b65321768dca02c6966cd7de9555f7b7801cb24` | [52338820334 ناجح](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52338820334) — Analyze و5/full وgate | [#340](https://github.com/AhmadKabawa/my_accounting_software/pull/340) — `40df6f90c0bc2eb511ed46670fd413874cefc4c4`، لا فرق ملفات عن الرأس المختبر | 4A |

## نقطة توقف بسبب نفاد رصيد Work — 2026-12-28 16:52 UTC

لم تكتمل الخطة. توقف تنفيذ Work بعد نفاد رصيد مساحة العمل، بعد دمج 3A–3C ورفع الدفعات التالية إلى GitHub. لا تغييرات على قاعدة بيانات حية، ولا ادعاء اختبار قبول تشغيلي. لا تعتمد أي فرع فحص كأنه مدمج. تحقق من الرؤوس الفعلية عند الاستئناف، ولا تعد تطبيق تغييرات سبق دمجها:

| مرحلة | آخر رأس مرفوع مؤكد | ملاحظة |
|---|---|---|
| 4A | [fa175d681](https://github.com/AhmadKabawa/my_accounting_software/commit/fa175d681ec024802024f65fcb217d6afd3a6af2) | PR #341 مسودة، CI الكامل ناجح بعد التوقف، لم يدمج |
| 4B | [b9ee2b81a](https://github.com/AhmadKabawa/my_accounting_software/commit/b9ee2b81aeaf95c8d4a61ddc4fc0156f0b979b07) | فرع resume-4b-integrated، إعادة التحقق بعد 4A |
| 4C | [76e1fefa](https://github.com/AhmadKabawa/my_accounting_software/commit/76e1fefa043921d793af2f18f54da2ca5fe06a3a) | فرع resume-4c-integrated، اختبار هوية المسودة بعد فقد رد الحفظ؛ أعد احتساب baseline من main بعد 4B |
| N-05 | [37087cfa](https://github.com/AhmadKabawa/my_accounting_software/commit/37087cfac5737a60fe333ad8f0f7bb46e5d2af00) | فرع reproduction؛ محاكاة فقط لفتح محرر بلا ID عبر الجلسات. لا تختَر تلقائياً أحدث مسودة لنفس الفاتورة؛ قد توجد مرتجعات جزئية مقصودة. قرار عقد الاسترداد عبر الجلسات منفصل |
| 5A | [72e45100c](https://github.com/AhmadKabawa/my_accounting_software/commit/72e45100c4cf0cb771d04aea0c0461879fb153ab) | فرع resume-5a-pos، سياق الوردية، السلة وحالة checkout غير المحسومة؛ CI الكامل غير مثبت |
| 5B | [1d030df8](https://github.com/AhmadKabawa/my_accounting_software/commit/1d030df8f801113640153e363e36e7d52694bf25) | فرع resume-5b-pos-close، retry التحميل الأولي للإغلاق؛ CI الكامل غير مثبت |
| 5C | [c10b202d](https://github.com/AhmadKabawa/my_accounting_software/commit/c10b202d7d66246a5478c37782348d3cbc0da0ab) | فرع resume-5c، صلاحية البنك وتنقل العملة مع Sidebar؛ CI الكامل غير مثبت |

باقي 5A–5C و6A–7 مفتوح حسب الخطة. تم التحقق من حفظ الرؤوس المذكورة على GitHub وليس من أي تغييرات محلية غير مرفوعة.

**تحديث التحقق بعد التوقف (17:48 UTC):** اكتمل CI للمرحلة 4A على `fa175d681ec024802024f65fcb217d6afd3a6af2` بنجاح Analyze والأجزاء الخمسة والبوابة. بقي PR #341 مسودة غير مدمجة، وmain عند `40df6f90c0bc2eb511ed46670fd413874cefc4c4`. عند الاستئناف راجع الرأس والأساس وحالة الفحوص قبل الدمج؛ لا تعِد CI للرأس نفسه دون داعٍ إذا بقي مؤهلاً.

- **نقل 4B:** بعد دمج 4A، استعمل فقط [فرق 047f8b52 إلى b9ee2b81](https://github.com/AhmadKabawa/my_accounting_software/compare/047f8b52eee2cfa4cf5f84ed129f766ab9ffb7c0...b9ee2b81aeaf95c8d4a61ddc4fc0156f0b979b07) (25 ملفاً؛ ثلاثة commits بالترتيب `bde3627f` ثم `ad4d13f7` ثم `b9ee2b81`). تطابق أساس الملفات الـ23 المعدلة مع رأس 4A المختبر، والملفان الجديدان غير موجودين فيه؛ أعد المقارنة على main الفعلي ثم ارفع الرأس واختبر CI كاملاً. لا تعِد نقل 3B/3C أو 4A.
- **نقل 4C:** [فرق b9ee2b81 إلى 76e1fefa](https://github.com/AhmadKabawa/my_accounting_software/compare/b9ee2b81aeaf95c8d4a61ddc4fc0156f0b979b07...76e1fefa043921d793af2f18f54da2ca5fe06a3a) ثلاثة commits و22 ملفاً؛ أعد احتساب baseline من 4B المدمجة فعلياً. استرداد المسودة عبر الجلسات N-05 يحتاج عقداً منفصلاً؛ يمكن للمستخدم المصرح فحص قائمة المرتجعات المرتبطة بالفاتورة وفتح المسودة المعروفة بالمعرّف. لا ادعاء اختبار قاعدة حية.


## دمج 4A بموافقة المالك — 2026-12-28 19:31 UTC

- [PR #341](https://github.com/AhmadKabawa/my_accounting_software/pull/341) مدمج في main عند `de36d87f05ef413450b7ce104b69eea19704c42b`؛ الرأس المختبر `fa175d681ec024802024f65fcb217d6afd3a6af2`، [CI 52340961431](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52340961431): Analyze + الأجزاء الخمسة + CI gate كلها ناجحة؛ مقارنة الرأس المدمج مع الرأس المختبر لا تحتوي أي فرق ملفات. لم تطبق أي هجرة حية.
- التالي 4B؛ فروع 4B–5C فحص وتحضير غير مكتملة الدمج، ولا تُدمج مباشرة. 
- خارج سلسلة التدقيق: [C1 #343](https://github.com/AhmadKabawa/my_accounting_software/pull/343) و[C2 #342](https://github.com/AhmadKabawa/my_accounting_software/pull/342) اجتازا CI على رأسيهما لكنهما مسودتان متفرعتان عن أساس أقدم. وصل كود الفرعين إلى main لاحقاً عبر دمج التكامل #344. بقي قبول الطباعة على الأجهزة والتحقق التشغيلي منفصلين.

**التحقق على main بعد دمج 4A (20:00 UTC):** أول [CI 52369353924](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52369353924) تجاوز جزء الاختبار 2/5 مهلة 12 دقيقة؛ لم يظهر فشل assertion في السجل المفحوص، وفشلت البوابة تبعاً لذلك. [CI 52372264550](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52372264550) على نفس commit `de36d87f05ef413450b7ce104b69eea19704c42b` اكتمل بنجاح Analyze والأجزاء الخمسة والبوابة، وما زال main عند ذلك الرأس. لا تغييرات لإخفاء المهلة أو تعديل الاختبارات. التالي 4B؛ لا يُعد هذا تحققاً من قاعدة حية.

## استئناف 4B ثم انقطاع Work — 2026-12-28 21:11 UTC

استؤنفت المهمة بنموذج GPT-6.2-Sol High ثم انقطع التنفيذ بحالة interrupted دون سبب ظاهر بعد أقل من دقيقتين. فرع المهمة زومن مع main عند `b22c81b17c68c6b4e9c9f38dc7bc61f25b5e9fa4` ورفع السجل (`55354f6b3a2d44059bd0e44f7a037791c5de77b0`)، ولا فرق عن main إلا سجل الحالة. [PR #344](https://github.com/AhmadKabawa/my_accounting_software/pull/344) مدمج ويشمل B10/B11 وC1/C2 وD1، [CI main 52376679714](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52376679714) ناجح. لم يثبت رفع أو دمج أي كود 4B جديد. شريحة 4B المحفوظة لا تُنقل حرفياً: حافظ على PosCollectionGateway، PosShiftHistoryGate وطباعة C1 X/Z (as_of، account ID، العملة وإعادة فحص التفويض مع اللقطة الأصلية)، ومسار D1 Reports عند تكييف pos_repository.dart وpos_shift_history_detail_page.dart وapp_go_router.dart. أعد مقارنة main الفعلي عند الاستئناف، اختبر typed reads وC1 print/blind cashier و4A، وادفع كل دفعة فور إنجازها. لا تطبيق هجرات حية.


## دمج 4C وتقرير نقطة العمل — 2026-12-28 21:46 UTC

تحققت مطابقة شجرة `main@0f3fce576451a8c93b183163136205089e8fe2f5` للرأس المختبر في [#347](https://github.com/AhmadKabawa/my_accounting_software/pull/347)، ونجح [CI الكامل](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52389073755) و[فحص المرتجعات الموجّه](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52391639874). زومن فرع المهمة. ابدأ من [#348](https://github.com/AhmadKabawa/my_accounting_software/pull/348): راجع نتيجة CI والأجزاء الخمسة والبوابة على الرأس والأساس المسجلين، وأصلح أي فشل قبل الدمج. بعدها 5B ثم 5C ثم 6A و6B و7. انقل فروق الفروع المحددة في الجدول، مع حفظ تغييرات main وإعادة فحص كل مرحلة مستقلة. استرداد مرتجع عبر جلسات بلا ID وتطبيق هجرات حية وقبول الأجهزة والصلاحيات الفعلية ما زالت منفصلة.


## دمج الدفعة المكتملة من 5A — 2026-12-28 22:10 UTC

بناءً على طلب المالك «تدمج المنتهي وتنظم الغير منتهي»، اجتازت دفعة [#348](https://github.com/AhmadKabawa/my_accounting_software/pull/348) على `584bb5520eebd800c3fbde38766f4d776c5388ad` [CI 52392968445](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52392968445) (Analyze والأجزاء الخمسة والبوابة). ثبت توافق الأساس `0f3fce576451a8c93b183163136205089e8fe2f5` ونجاح [CI main 4C](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52392245046). تمت مراجعة 15 ملفاً من POS والمحاسبة والرواتب واختباراتها؛ شروط `updated_at` تعتمد أعمدة/قيود/trigger موثقة موجودة لا هجرات جديدة. تم الدمج إلى `main@fed5111e9e8b90c27c3735a5e171751ca5088f06`، ولا فرق ملفات عن الرأس المختبر. [CI main 5A](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52396307525) بانتظار التحقق.

هذا دمج **دفعة 5A المكتملة فقط**؛ لا إغلاق كامل لكل معرفات 5A. تبقى موافقات وعقود backend وحقوق JWT والأجهزة وINV-03/04/07/W-01 وHR-01/02/03 وPAY-02/03 وACC-08 وPOS-09 وسائر البنود الموثقة. مزامنة فرع المهمة مع main الفعلي مطلوبة في الاستئناف مع الحفاظ على هذا السجل. 5B ثم 5C و6A و6B و7 تُراجع بالترتيب من رؤوس الفحص الأحدث في جدول الحالة أعلاه، وليس بدمج فروع preflight مباشرة. العمل في Work متوقف نظراً للرصيد المتوقع؛ لا عمل إضافي أو تطبيق هجرات حية تم.

**توقف Work بسبب نفاد الرصيد (2026-12-28 22:16 UTC):** أُنشئت مسودة [5B #350](https://github.com/AhmadKabawa/my_accounting_software/pull/350) على `9d25d715670d4d30d9c58ca838e8a0a268ce6634` وفوق 5A المدمجة `fed5111e9e8b90c27c3735a5e171751ca5088f06`. [CI 52397131894](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52397131894) جارٍ. لا تعتمد نتيجة غير مكتملة؛ الخطوة التالية التحقق من المرشح ودمج الدفعة المؤهلة فقط. بقية 5B و5C–7 محفوظة في الجدول. لم يشغّل Dot نموذجاً بديلاً أو يغيّر كوداً بدلاً من Work.

**التحقق 22:25 UTC:** [CI main 5A 52396307525](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52396307525) ناجح كاملاً (Analyze، 5 أجزاء، gate) على `fed5111e9e8b90c27c3735a5e171751ca5088f06`. 5B #350 لا تزال بانتظار CI الكامل، ولم تتغير رؤوس main أو PR.

## نتيجة CI 5B وتغيّر main — 2026-12-28 22:40 UTC

[CI 52397131894](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52397131894) ناجح كاملاً على رأس [#350](https://github.com/AhmadKabawa/my_accounting_software/pull/350) `9d25d715670d4d30d9c58ca838e8a0a268ce6634` المبني على `fed5111e`. لكن main تحرّك بعد دمج [#346](https://github.com/AhmadKabawa/my_accounting_software/pull/346) إلى `d918432a1440eab5f4461e877470c1a9e2859176`، والمرشح 5B أمامه 5 وخلفه 10 commits، وGitHub يعرض mergeable=false. لا يحق دمج هذا الرأس دون مزامنة main وإعادة CI الكامل على الرأس المحدث. لا تداخل مسارات مباشر بين 15 ملفاً في 5B وملفات #346 عند المقارنة، لكن التكامل يحتاج تحققاً جديداً. لا تدمج #346 مرة أخرى، ولا تعتبر ملفات SQL_PENDING نشراً حياً. تم الحفاظ على 5B ومسودة PR؛ نقطة الاستئناف مزامنة الفرع مع main وتحديث #350 ثم CI كامل، وبعدها 5C–7 حسب الخطة. حافظ على مسارات المالكين والتحويلات المالية الجديدة عند 5C و6A. لم تُعد Work بسبب نفاد الرصيد ولم يُغيّر الكود.

**تدقيق إضافي 22:43 UTC:** GitHub يعرض #350 الآن mergeable=true، لكنه ما زال مسودة متفرعة 5 أمام/10 خلف main `d918432a`. تطابقت blobs الـ13 المعدلة بين أساس 5B القديم والجديد، والملفان الجديدان غير موجودين على الأساسين؛ لذا المزامنة مع main ثم CI كامل للرأس الجديد هي الخطوة، لا إعادة كتابة الكود أو إعادة تشغيل CI القديم. عند 5C حافظ على مدخل المالكين والتحويلات وصلاحياتهما في finance overview وshell destinations؛ وعند 6A حافظ على مفاتيح localization الجديدة. PR #349 (تصميم POS Counter) منفصل ومتداخل مع كتالوج 4B/controller 5A/close 5B؛ لا يُدمج كبديل للمرحلة. للاستفادة من حالات قبول POS-02 المتبقي: مفضلة مصرح بها في الصفحة 50 من كتالوج كبير، وعند cap لا تظهر نتيجة جزئية على أنها «لا مفضلات». يبقى فلتر خادمي للمفضلات قبل pagination هو شرط الإغلاق الحقيقي. لا تغييرات قاعدة حية.

**تدقيق تسليم المراحل 23:50 UTC:** الفروق المتتالية المحفوظة الأحدث، بعد 5B، هي [5C: 9d25d715…b8211be3](https://github.com/AhmadKabawa/my_accounting_software/compare/9d25d715...b8211be3) (commit واحد/11 مساراً)، [6A: b8211be3…907ed58b](https://github.com/AhmadKabawa/my_accounting_software/compare/b8211be3...907ed58b) (7 commits/69 مساراً)، [6B: 907ed58b…37294c59](https://github.com/AhmadKabawa/my_accounting_software/compare/907ed58b...37294c59) (3 commits/مساران). جميع الأسس أسلاف رؤوسها؛ انقل فرق المرحلة وحده فوق الدمج الفعلي السابق، ولا تستبدل الشجرة. تتداخل 6A مع #346 في سبعة ملفات: app_di.dart وpayment_editor_cubit.dart وpayment_editor_screen.dart وpayment_vouchers_screen.dart وfinance_go_routes.dart وfinance_routes.dart وkey_registry.dart؛ احفظ عقود الدفع للمالكين والتنقل وDI واختبر owner-payment/owners-transfers/routes مع حارس الطبقات. 6B فقط debounce بحث دليل الحسابات وإعادة استخدام الشجرة وإلغاء الطلب عند الخروج، لا تقيس أداء overview ذي الطلبات السبعة. #349 تغير إلى `fe6078b2` وCI أخضر على main الحالي، لكنه مسودة مستقلة؛ يتكرر إصلاح retry في pos_close.dart مع #350. إذا سبق أحدهما، وحّد مسار retry مع حفظ منع تحميل متوازٍ وعدم مسح إشعار غير متعلق بالخطأ وإخفاء قيم blind cashier. لا إعادة تشغيل أو دمج أو تغيير قاعدة حية دون تفعيل الاستئناف.

**استئناف 23:50 UTC:** Work زامنت [#350](https://github.com/AhmadKabawa/my_accounting_software/pull/350) مع main `d918432a`؛ الرأس `a0efe27232bfe73f854eacb6903fd334a0ca6043` أمام main بستة commits وخلفه صفر، و[CI جديد 52411788852](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52411788852) جارٍ. دفعة 5C الأحدث تكييفاً مع المالكين والتحويلات محفوظة في [48428069df9a069326cdc7f019fdf4b3fe7a5eeb](https://github.com/AhmadKabawa/my_accounting_software/commit/48428069df9a069326cdc7f019fdf4b3fe7a5eeb)، وهي commit واحد/11 ملفاً فوق رأس #350 المحدث. انقل فرقها وحده بعد الدمج الفعلي لـ5B ثم راجع 6A و6B وفق الفروق السابقة. فحص CI ودمج 5C لم يثبت بعد. Work أجابت تقرير المالك عن المتبقي؛ لا إعادة تشغيل مكررة.


## استئناف وتحضير متوازٍ — 2026-12-28 23:58 UTC

- #350 رأس `a0efe27232bfe73f854eacb6903fd334a0ca6043`، أساس `d918432a1440eab5f4461e877470c1a9e2859176`، 6 commits أمام main وصفر خلفه، 15 ملفاً. [CI 52411788852](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52411788852) ما زال جارياً؛ Analyze ناجح، الأجزاء الخمسة والبوابة غير مثبتة بعد. لا دمج قبل نجاحها.
- تم تثبيت 5C في فرع [audit-stage/development-foundation-5c](https://github.com/AhmadKabawa/my_accounting_software/tree/audit-stage/development-foundation-5c) على commit `48428069df9a069326cdc7f019fdf4b3fe7a5eeb` (11 مساراً، فوق رأس #350). راجع الصلاحيات والـbreadcrumb والوجهات؛ حافظ على owners/transfers. افتح PR مستقل إلى main بعد دمج #350 الفعلي.
- تكييف 6A: [691bdcca](https://github.com/AhmadKabawa/my_accounting_software/commit/691bdcca8628f7358232e1d6e10b9ecd98e8c409) فوق 5C الحالية؛ نقل الفرق وحده من b8211be3 إلى 907ed58b. تطابقت blobs كل المسارات الأخرى على الأساسين؛ اندمجت سبعة ملفات متداخلة ثلاثياً دون تعارض (DI، editor cubit وشاشتا السندات، finance route files، key_registry). راجع فرق 69 ملفاً، ونجحت مطابقة جميع blobs في شجرة المرشح، والجرد المحفوظ ينخفض من 118 مفتاحاً/131 occurrence إلى 94/105 بلا نمو. هذا ليس تشغيل Dart للحارس؛ شغّل CI وراجع owner-payment/contracts/transfers/routes بعد 5C المدمجة.
- تكييف 6B: [5926de9e](https://github.com/AhmadKabawa/my_accounting_software/commit/5926de9e0fcb509ba2773c9c0c9d14f690411cc3) فوق 6A المحضرة؛ نقل فرق 907ed58b..37294c59 (chart_section واختبار accounting_screen؛ تطابق أساس الملفين). لا قياس أداء ميداني أو قبول الأجهزة حتى الآن.
- بيئة الاستئناف لا تحتوي Flutter/Dart، وCLI غير مصادق للوصول إلى المستودع؛ استُعمل موصل GitHub وعمليات Git على الملفات المتداخلة فقط. لم يجر أي تنسيق أو نشر/تعديل لقاعدة البيانات الحية أو عقود الكتابة المالية. فروع التحضير لا تعد مدمجة ولا تستعمل بدل PR على main. زومن فرع المهمة مع main مع الحفاظ على السجل.
- التالي: تحقق من CI 52411788852 على رأس #350 الحالي وأساسه الفعلي؛ دمج الدفعة فقط إذا نجحت كل البوابات، ثم 5C ثم 6A و6B بالترتيب. البنود الأخرى من 4C/5A/5B/6A/6B/7 تبقى كما في الخطة ولا تُعتبر منجزة.


## دمج دفعة 5B وفتح 5C — 2026-12-29 00:03 UTC

- [#350](https://github.com/AhmadKabawa/my_accounting_software/pull/350) اجتاز [CI 52411788852](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52411788852) كاملاً على `a0efe27232bfe73f854eacb6903fd334a0ca6043` فوق `d918432a1440eab5f4461e877470c1a9e2859176`: Analyze + Chrome + الأجزاء الخمسة + CI gate ناجحة؛ تحققنا من الأساس والرأس مجدداً قبل إخراج PR من المسودة والدمج. main الآن `6f72452ba3d7ed8caac96a5e93c80afe1b747519`، شجرته `9016c2628526e76ed929aa5d58d655e8db9e8c67` مطابقة تماماً للرأس المختبر. [CI main 52413417604](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52413417604) بانتظار التحقق. هذا دمج للدفعة المكتملة، وليس إغلاقاً لكل 5B.
- زومن فرع 5C المستقل مع main الفعلي دون تغيير شجرته المحضرة، وحُفظت الملكية والتحويلات. [#351](https://github.com/AhmadKabawa/my_accounting_software/pull/351) مسودة على `db1093665567574285e87c61d104214cfc14c31b` فوق `6f72452ba3d7ed8caac96a5e93c80afe1b747519`؛ فرق 11 ملفاً فقط، ahead=2/behind=0. [CI 52413476977](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52413476977) جارٍ.
- فروع 6A و6B المحضرة في التحديث السابق محفوظة؛ عند نجاح 5C تحقق من تطابق الشجرة مع 48428069، وزامن رأس 6A على main بعد الدمج مع حفظ كامل الفرق 69 ملفاً؛ ثم افتح PR مستقل وCI كامل. لا تعتمد الحساب النصي للـbaseline كبديل عن حارس Dart.
- المرحلة التالية: تحقق من CI #351 على الرأس والأساس أعلاه، أصلح أي فشل قبل الدمج، ثم انقل 6A. لا SQL حي أو تنسيق أو تغيير عقد كتابة مالي.


**متابعة 2026-12-29 00:08 UTC:** فشل [CI 52413476977](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52413476977) في Analyze على رأس #351 السابق `db109366` بسبب تحذيري `unnecessary_non_null_assertion` في اختبار breadcrumb. صُححت علامتا ! فقط في `fd2c48943ea04384e240bbf95883c1e8465726a4`، وأطلق [CI 52414030355](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52414030355). لا تعديل للحراس أو تنسيق. نُقل تصحيح الـblob نفسه إلى 6A `f544dae5cfef92765287172861f49169496f65a3` (فرق 69 ملفاً)، 6B `08bfd8d58ac789402d86d0f8d68a7ce8a05d80ea` (فرق ملفين)، وإصلاح INV-09 `75496bede7e70d369737925f04cdf736123197b3` (فرق 5 ملفات)؛ لا دمج قبل نجاح المراحل السابقة.

**INV-09 / مرشح جديد:** [فرع fix/development-foundation-inv09-preflight](https://github.com/AhmadKabawa/my_accounting_software/tree/fix/development-foundation-inv09-preflight) يترك حركات variant المقروءة عند فشل ملخص المتوفر أو تكاليف الوحدة، لا يعرض صفراً وهمياً، يبقي الجزء الناجح ويعرض تحذيراً مترجماً وإعادة محاولة (تحديث القراءة الحالية)، ويرفض الرد القديم بعد تغيير query أو scope. أضيفت اختبارات الفشل والاسترداد وفقد الصلاحية وRTL/dark والهاتف والحاسوب. Brief في commit `149c4af2`. لم يشغّل Dart محلياً؛ [CI push 52414132446](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52414132446) على رأس التحضير الجديد فحص متراكم فقط وليس إثبات قبول للمرحلة على main. انقل فقط فرق INV-09 بعد 6B الفعلية، وتحقق من CI المستقل. لا تغييرات SQL/مالية.

## دمج تطوير الكاشير والقائمة بطلب المالك — 2026-12-29 00:13 UTC

- الفرع الأصلي [fix/sidebar-catalog-inventory-overviews](https://github.com/AhmadKabawa/my_accounting_software/tree/fix/sidebar-catalog-inventory-overviews) عند `a6b2dd5e64a567a135a4cc011366c1e550f19def` يحتوي كامل رأس #349 (`fe6078b238ef7b968827544e57d3a8103bb3a6e4`) واثنين من commits اللاحقة؛ لا دمج منفصل لـ#349 ولا حذف للفرع. فحصه السابق [52404502959](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52404502959) فشل بستة اختبارات في أربعة shards مرتبطة بالقائمة وتكافؤ المسارات وجرد الشاشات.
- حُفظ الدمج التحضيري في [#352](https://github.com/AhmadKabawa/my_accounting_software/pull/352)، فرع `integration/development-foundation-sidebar-pos`، رأس `c2bbff9edb3f386ae747ba8599e2abbf1048ab27`؛ commit دمج له أبوان هما رأس الفرع الأصلي ورأس 5C المصحح. 64 مساراً في الفرق الأصلي فوق الأساس المشترك + 3 اختبارات وتوثيق التدقيق (67 مساراً إجمالاً فوق 5C). تطابقت جميع blobs غير المتداخلة؛ احتُفظ بصور أدلة التصميم، وظائف الكاشير، وعقود القراءة. حُل تعارض pos_close بحفظ إعادة المحاولة المحمية من #350، ودُمج destinations مع صلاحيات 5C. صححت الاختبارات لتثبت فصل الماركات، عنوان الكتالوج، تكافؤ جميع المسارات، ووجود صفحة نظرة المخزون في التدقيق.
- **غير مدمج بعد**: انتظر نجاح #351 أولاً ثم زامن #352 مع main المدمج فعلياً (مع حفظ شجرته وكل الآباء)، شغّل CI كامل على رأسه الجديد، ولا تدمج قبل نجاحه. بعده زامن 6A ثم 6B وINV-09 مع الشجرة الجديدة دون إسقاط مفاتيح POS أو المخزون وبدون تغيير العقود المالية أو SQL. لا داعي لإعادة تطبيق #349 بعد إثبات أن كامل رأسه في main.

**متابعة التحضير:** فحص [main 52413417604](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52413417604) بعد #350 ناجح بالكامل. [CI #352 52414945594](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52414945594) بدأ على الرأس المذكور وAnalyze ناجح؛ لا تزال الأجزاء الخمسة جارية.
- حافظنا على دفعات التحضير السابقة وركبناها فوق مرشح #352: 6A `a845fc4bff17345cb7a8d53c182b649d948720b1` (التداخل الوحيد في key_registry، دمج ثلاثي نظيف واحتفاظ بمفاتيح PosCounter)، 6B `5d4446eaa71d21156ed1036a1d4781c553230b8a` (ملفان بلا تداخل)، INV-09 `93da06c8c05fb8bf1db3dfe521cbf9739ffda60d` (التداخل الوحيد inventory_keys، دمج ثلاثي نظيف يحتفظ بمفاتيح نظرة المخزون والتحذير). عناوين الفروع كما سبق، وكل commit سابق محفوظ كأب للدمج؛ `52414132446` ألغي بعد تحديث فرع التحضير، وليس نجاحاً. [CI push 52415201653](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52415201653) على رأس INV-09 الجديد، فحص تحضير متراكم فقط.
- **INV-02 / مرشح أداء إضافي:** [audit-stage/development-foundation-inv02-preflight](https://github.com/AhmadKabawa/my_accounting_software/tree/audit-stage/development-foundation-inv02-preflight) عند `d7d14d8dfd0ac863728ab7a7e633cd6e2735a18e` (3 ملفات فوق INV-09). يوحد طلبات العد الدقيق لتبويب الحد الأدنى وبطاقتي الحد الأدنى/قيد النقل، يستخدم العدد من الصفحة الحالية عند بدء snapshot للـtab المختار، ويتشارك العد عبر تغيير الصفحة والفرز والتبويب. يبدل snapshot عند تعديل عوامل التصفية أو refresh، ويحمي من العد المتأخر بعد فقد الصلاحية، ولا يعطي أصفاراً بديلة عند الفشل أو totalIsExact=false. أضيفت اختبارات عد الطلبات وتغيير المستودع وإعادة التحميل وفشل العد وفقد الصلاحية. **غير مختبر محلياً وغير مدمج**؛ ثبت فرق 3 ملفات مستقل على main بعد INV-09 وشغّل CI، ولا تعتبر توفير عدد الطلبات المقاس ميدانياً أو قبول الأداء بالزمن مكتملاً.

## إغلاق 5C — 2026-12-29 00:22 UTC

- [#351](https://github.com/AhmadKabawa/my_accounting_software/pull/351) دُمج بعد اجتياز [CI 52414030355](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52414030355) كاملاً: Analyze وChrome والأجزاء الخمسة والبوابة ناجحة، رأس `fd2c48943ea04384e240bbf95883c1e8465726a4`، أساس `6f72452b`، 11 ملفاً، صفر خلف main عند الدمج. main `96652f9b8d2809ca4681602f04f42a238770d5b9` وشجرته `d99a0172757352cd0a534edb63a0fbfd940a6c22` مطابقة تماماً للرأس المختبر. [CI main 52416181953](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52416181953) بانتظار التحقق.
- #352 يحتوي كامل رأس 5C الموافق لشجرة main الجديدة؛ تحققنا من أن شجرة دمجه التجريبية ما زالت `026d72492be72fd18d7f39fc56a1f33645933ebe`. لا إعادة كتابة الفرع الأصلي. انتظر بوابة CI على رأس #352؛ عند الدمج تحقق من base الحالي وكونه محتوى 5C نفسه ومن شجرة merge ref المطابقة للرأس المختبر، ومن أي متطلبات حماية الفرع. إن تغيرت الشجرة أو رفضت حماية الفرع، زامن رأس #352 وكرر CI كاملاً؛ لا تجاوز للبوابات.
- INV-02: أضيف اختبار تعارض عد قديم بعد تغيير المخزن وتشارك طلبات العد المتزامنة، رأس فرع التحضير الحالي `fc0568f31692e61f4b9367235dc6c54d7411abab`. لا قبول أو دمج قبل CI مستقل.

## إغلاق دمج الكاشير والقائمة وفتح دفعة 6A — 2026-12-29 00:27 UTC

- **تم دمج فرع المالك `fix/sidebar-catalog-inventory-overviews` بالكامل في main عبر [#352](https://github.com/AhmadKabawa/my_accounting_software/pull/352)** بعد [CI 52414945594](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52414945594) ناجح على رأس `c2bbff9edb3f386ae747ba8599e2abbf1048ab27` (Analyze وChrome و5 shards والبوابة). main السابق أصبح رأس 5C المدمج بشجرة مطابقة دون تغيير محتوى؛ تحقق من أن merge ref فوق main الفعلي له الشجرة ذاتها المختبرة قبل الدمج، ولم نجر مزامنة شكلية تعيد تشغيل الاختبارات على محتوى مطابق. أُعيد التحقق بعد إخراج المسودة والدمج باستخدام expected_head_sha. main الآن `dc2c4cbd5bd23f3110dd120195f08719697f9d4a`، الشجرة `026d72492be72fd18d7f39fc56a1f33645933ebe` مطابقة للرأس المختبر. أثبتت المقارنة أن الفرع الأصلي أمام main بصفر commits، وكذلك رأس #349 أمام main بصفر، وGitHub أغلق #349 كمدمج تلقائياً؛ لم يُحذف فرع المالك أو أي من صور تصميمه. [CI main 52416831443](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52416831443) بانتظار التحقق.
- **6A قيد الفحص:** [#353](https://github.com/AhmadKabawa/my_accounting_software/pull/353)، فرع `audit-stage/development-foundation-6a-preflight`، رأس `e4bcb020cb22ca2878ba09befb96c867fd45843e`، أساس `dc2c4cbd5bd23f3110dd120195f08719697f9d4a`، 69 ملفاً، behind=0. شجرة الدفعة نفسها المحضرة `e6470f532e14bea3512a95fa18ccef248c19560c` دون فقد تعديلات الكاشير. [CI 52416897082](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52416897082) جارٍ. لا دمج قبل نجاح Analyze وChrome والأجزاء الخمسة والبوابة. بعده زامن 6B من فرق ملفين فقط، ثم INV-09 من خمسة ملفات وINV-02 من ثلاثة، مع اختبار كل دفعة مستقلاً. نتائج CI التحضير المتراكم لا تكفي لدمج المراحل المستقلة.
- POS-02 ما زال غير مكتمل: `pos_catalog_products` لا يقبل IDs للمفضلة؛ الكاشير الجديد يجمع المفضلات محلياً عبر صفحات متعددة، وليس فلترة خادمية قبل pagination. تعديل RPC/عقد الخادم يحتاج الموافقة المحددة في الخطة. بقية 4C/5A/5B/6A/6B/7 غير المنجزة تبقى كما وثقت؛ لم ننشر DB أو SQL أو ننفذ تنسيقاً.

## دمج دفعة 6A وبدء 6B — 2026-12-29 00:47 UTC

- [#353](https://github.com/AhmadKabawa/my_accounting_software/pull/353) **مدمج** بعد نجاح [CI 52416897082](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52416897082) كاملاً على الرأس `e4bcb020cb22ca2878ba09befb96c867fd45843e`، 69 ملفاً، behind=0. main الآن `a0422b22c530bb75258d2e66d9d952f9aafaca9b` وشجرته `e6470f532e14bea3512a95fa18ccef248c19560c` مطابقة للرأس المختبر. الدفعة المنقولة للطبقات ليست إغلاقاً لكل عقود 6A المتبقية.
- [CI 52415201653](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52415201653) التحضير المتراكم لـ6B وINV-09 نجح على `93da06c8`. لا نعدّه بديلاً عن CI المستقل.
- فتح [#354](https://github.com/AhmadKabawa/my_accounting_software/pull/354) لدفعة بحث الحسابات ACC-06 فقط (ملفان) بعد مزامنة فرع 6B مع main، رأس `ede5d82459bc3b343ee32c8777e2ade14a83b649`، أساس `a0422b22c530bb75258d2e66d9d952f9aafaca9b`، behind=0. [CI 52419635414](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52419635414) جارٍ؛ لا دمج قبل نجاح كامل. INV-09 ثم INV-02 محفوظان.

**تحضير متوازٍ أثناء #354:**
- INV-02: فرع الاختبار `fix/development-foundation-inv02-ci` يحمل نفس رأس التحضير `fc0568f31692e61f4b9367235dc6c54d7411abab`، [CI 52419746710](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52419746710). هذا فحص تحضير متراكم لا يُغني عن CI مستقل بعد INV-09.
- INV-10: [فرع audit-stage/development-foundation-inv10-preflight](https://github.com/AhmadKabawa/my_accounting_software/tree/audit-stage/development-foundation-inv10-preflight) عند `f3aa24a6c019255a2fd03f7f0a21120aa92b8ecb`، فرق 3 ملفات فوق INV-02. يحافظ على الأربعة مؤشرات الخادمية المنفصلة، ويشارك نفس العدّ والفشل عبر الترقيم/الفرز/حالة العرض، ويجدد snapshot مع الفلاتر/المستودع/refresh/نجاح حفظ جزئي أو كامل؛ الرد المتأخر أو الصلاحية المفقودة لا يعرض قيمة. اختبارات طلبات/فشل/retry/scope مضافة؛ لا تغيير صلاحيات أو SQL أو عقد الكتابة. قياس الأداء الميداني وCI المستقل باقيان.
- FIN-03 تكملة 6A: [فرع fix/development-foundation-fin03-country-preflight](https://github.com/AhmadKabawa/my_accounting_software/tree/fix/development-foundation-fin03-country-preflight) عند `83fba8cc1c7553776a652a7d068262bccf747f34`، فرق 9 ملفات فوق INV-10. نقل CountryPickerCubit من IApiClient مباشرة إلى CurrencyCountryLookup في Domain، تنفيذ Data وDI، حفظ param/limit/order وID/inactive/error ورفض الرد القديم وبعد disposal. اختبارات transport وCubit وتكييف fixtures. baseline ينقص مفتاحاً واحداً (جرد نصي 94→93؛ الوقائع 105→104)، لا تخفيف/استثناء. [CI push 52420201207](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52420201207) تحضير متراكم. غير مدمجة؛ افصل فرق هذا المرشح لاحقاً من INV-10 بعد دمج الدفعات السابقة.
- PAY-04: [فرع audit-stage/development-foundation-pay04-preflight](https://github.com/AhmadKabawa/my_accounting_software/tree/audit-stage/development-foundation-pay04-preflight) رأس `76609e6b4a6882eaff82199667882b05bd34ddd1`، فرق 3 ملفات فوق FIN-03. قائمة الرواتب تربط metadata بالصفحة الفعلية وبمراجعة الطلب، لا تُحدّثها استجابة A-B-A أو refresh قديم، تمحو صفوف الشهر السابق عند تبديله، تحتفظ بالقراءة المقبولة في refresh/failure لنفس الاستعلام وتمنع العمليات حتى ready. الاختبارات الثلاثة تعيد إنتاج السباقات وفشل القراءة. لا تعديل PayrollRemote/RPC أو عقود الحركة/الدفع؛ لا تشغيل محلي. يلزم فحص مستقل بعد المراحل السابقة؛ PAY-05/06 و5A لا تعتبر منجزة بهذا.

## إغلاق ACC-06 ومتابعة الفحوص

- [#354](https://github.com/AhmadKabawa/my_accounting_software/pull/354) **مدمج** بعد [CI 52419635414](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52419635414) ناجح على `ede5d82459bc3b343ee32c8777e2ade14a83b649` (Analyze وChrome والأجزاء الخمسة والبوابة). main `c5746855693707cd687ba7aa10bf06f71fbe7582`؛ الشجرة `f944a5ee9a691a095e89fa783769bf955139a50e` مطابقة للرأس المختبر. فرق ملفين فقط؛ لا قياس ميداني لزمن التحميل بعد.
- [#355](https://github.com/AhmadKabawa/my_accounting_software/pull/355) INV-09 مسودة على `1eb702bad9fe00a69d7fbfd5de36c43274e88464`، [CI 52420682289](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52420682289) جارٍ. يحتوي رأس #354 كاملاً، خمسة ملفات إضافية فقط بعد الدمج؛ تحقق من الشجرة وأساس merge ref الفعلي قبل الدمج.
- فحص التحضير المتراكم [INV-02 52419746710](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52419746710) و[INV-10 + FIN-03 52420201207](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52420201207) ناجحان كاملاً (Analyze و5 shards والبوابة). لا يعد ذلك دمجاً؛ يلزم PR وCI مستقل لكل دفعة. PAY-04 غير مختبرة بعد.

## إغلاق INV-09 والتحضير المستقل لـINV-02

- [#355](https://github.com/AhmadKabawa/my_accounting_software/pull/355) **مدمج** بعد نجاح [CI 52420682289](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52420682289) بالكامل (Analyze وChrome وخمسة shards والبوابة) على الرأس `1eb702bad9fe00a69d7fbfd5de36c43274e88464`. الأساس الفعلي عند الدمج `c5746855693707cd687ba7aa10bf06f71fbe7582` يحمل شجرة #354 المختبرة. خمسة مسارات فرق؛ merge ref قبل الدمج يطابق الرأس المختبر. main `cb4b721982cd5943305827635834b7bb64e58fd1`، الشجرة `599524f1d35fa574760df32481808e3e13998de8` مطابقة حرفياً. إصلاح فشل القراءة الجزئية وretry ومنع stale/scope في نظرة المخزون.
- [#356](https://github.com/AhmadKabawa/my_accounting_software/pull/356) مسودة INV-02، رأس `3359192324d98cebc689851c3dd8f2ab9fa1fe35` يضم كامل رأس #355، نفس شجرة التحضير الناجح `99658508558e0202d59e36da54e32466bdf7fbd9` وثلاثة ملفات فوقه. [CI 52422534373](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52422534373) in_progress؛ يلزم CI المستقل قبل الدمج. INV-10 وFIN-03 فحص التحضير المتراكم ناجح، PAY-04 محفوظ.

### دفعات CI المستقلة المتوازية بعد دمج INV-09

| الدفعة | PR / رأس مستقل | فرقها عن الدفعة السابقة | CI |
|---|---|---:|---|
| INV-02 | [#356](https://github.com/AhmadKabawa/my_accounting_software/pull/356) `3359192324d98cebc689851c3dd8f2ab9fa1fe35` | 3 | [52422534373](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52422534373) in_progress |
| INV-10 | [#357](https://github.com/AhmadKabawa/my_accounting_software/pull/357) `32cacf187cc5b1b2aca87526c53fe320da770b91` | 3 | [52422725483](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52422725483) in_progress |
| FIN-03 | [#358](https://github.com/AhmadKabawa/my_accounting_software/pull/358) `f46742cda9e62a5f56c94614a840715b818f6cbe` | 9 | [52422777699](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52422777699) queued |
| PAY-04 | [#359](https://github.com/AhmadKabawa/my_accounting_software/pull/359) `5f88507dcd7b2e5c7a97e3ca7b7be5e9fde82b5f` | 3 | [52422830606](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52422830606) queued |
| INV-07 safeguards | [#360](https://github.com/AhmadKabawa/my_accounting_software/pull/360) `f8e30cbe52f2c392e42c5ac987986c56cdc38e50` | 2 | [52423112440](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52423112440) queued |

- #360 يثبت خلل الحفظ متعدد الطلبات عند تغير AccessState أثناء upsert أو أثناء delete batch رغم بقاء صلاحية المستودع؛ يجمد سياق العملية، يتوقف بعد إقرار الدفعات السابقة، يبقي التعديلات غير المقر بها قيد المسودة في المحرر الحي، ولا يعرض نجاحاً كاملاً أو يعيد جلب بيانات نطاق جديد. اختباران لانتقال A→B وأيضاً A→B→A أثناء الحفظ. لا تغيير لعقد الكتابة، ولا ضمان لذرية الحفظ أو استرداد timeout-after-commit أو مسودة بعد إغلاق المحرر. يلزم CI مستقل وموافقة لعقد backend إن أريد إغلاق INV-07 بالكامل.
- ترتيب الدمج: 356 ثم 357 ثم 358 ثم 359 ثم 360. الفحوص التراكمية السابقة ليست بديلاً عن CI لكل رأس. لا دمج قبل نجاح كامل والتحقق من أساس الدمج الفعلي وشجرة merge ref ومطابقتها للرأس المختبر ومن فرق الدفعة المستقل؛ أي تغير في المحتوى يتطلب مزامنة/فحصاً جديداً.

- ACC-08 تحضير جزئي إضافي: [audit-stage/development-foundation-acc08-scope-preflight](https://github.com/AhmadKabawa/my_accounting_software/tree/audit-stage/development-foundation-acc08-scope-preflight) رأس `b08c36274eb2105034716716dab30b14820df90a` وفرق ملفين فوق #360. حارس `_mutate` يرفض إرسال كتابة الحساب/الربط بعد تغير السياق أثناء قراءة التحقق، حتى لو بقيت صلاحية الإدارة أو أعيد الفرع السابق A-B-A. لا يغير القواعد/العقد/النتيجة المقر بها ولا يحمل نطاقاً مختلفاً بسبب refresh العملية القديمة. اختباران مؤجلان ولا CI مستقل بعد؛ بعد #360 جهّز PR مستقل. **هذا لا يثبت ACC-08 على JWT/RLS** ولا يحل حدود الفرع المعتمدة بالخادم.
- [CI main بعد #353 52419565928](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52419565928) ناجح كاملاً؛ [main بعد #354 52422314617](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52422314617) جارٍ؛ [main بعد #355 52422590087](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52422590087) بانتظار التنفيذ. لا خلط بين CI main وCI PR.

### المتبقي للعمل عند آخر رأس مثبت (لا إغلاق مبكر)

| المرحلة | عمل آمن متبقٍ / تحقق | العائق أو الموافقة |
|---|---|---|
| 4C | قبول retry داخل المحرر منجز؛ N-05 استرداد معرف المسودة بعد إعادة التشغيل والجلسات | عقد اكتشاف/استرداد معتمد واختبار idempotency على بيئة اختبار |
| 5A | INV-07 وACC-08 تحضير guard جزئي؛ مراجعة INV-03/04 وW-01، HR-01/02/03، PAY-02/03، POS-09 | تطبيق/اختبار سياسة المستودعات والـRLS/JWT، ذرية الموظف، استرداد الطلب والحركة المالية وحدود التسوية؛ لا تشغيل قاعدة حية بلا موافقة |
| 5B | POS-02، PP-09، INV-01/05 (lookup للأرصدة/التحويل/الجرد)؛ إثبات البحث قبل pagination | POS المفضلة ورمز الطرف يحتاجان توسعة عقد مناسبة؛ lookup وفق عقد القراءة الخادمي المتاح |
| 5C | دفعة التنقل مدمجة؛ تدقيق صلاحيات الأدوار الفعلية | JWT ضمن القبول 7 |
| 6A | دمج FIN-03 بعد CI، ثم إعادة جرد baseline على main حسب FIN-03/04، PO-INV-05/06، ORG-05، PP-03/04/05، CAT-03/PP-06/08؛ لا إغلاق كل بند من اسم الدفعة | إكمال العقود المتبقية والتحقق من كل مخالفة دون استثناءات |
| 6B | دمج الدفعات المستقلة #356–359، مراجعة بقية W/POS/ACC/INV/HR/PAY/PP/FIN-UX/CAT حسب خريطة الخطة، قياس HTTP/bytes/time والاختبارات responsive/RTL/dark | البيانات وبيئة قياس/قبول معتمدة؛ لا تغيير سياسة المال أو ملكية البيانات |
| 7 | مصفوفة المنتج/السعر/الشراء/المخزون/البيع/المرتجع/المصروف/القيد/الوردية، قبول الطباعة والصلاحية | جهاز طباعة فعلي واختبارات بيئة clone/JWT؛ لا ادعاء قبول لم يحدث |

1B تنسيق لدى المالك كما سبق؛ لا عمل على dart format ضمن المهمة.

### 6A — تحضير إضافي لطبقات الخصائص

- [audit-stage/development-foundation-attributes-failure-preflight](https://github.com/AhmadKabawa/my_accounting_software/tree/audit-stage/development-foundation-attributes-failure-preflight)، الرأس `f6469c306b4a40d8c1209d32fe19b4053d1a5ddb`، سبعة ملفات فوق ACC-08. نقل مفاتيح constraintViolation/ERP27/ERP28/duplicateCode/inUse فقط إلى Domain مع نفس النصوص والمفاتيح العربية/الإنجليزية وcompatibility aliases، تحديث registry ومستهلك الحذف وData واختبارات 23514/ERP28. إزالة إدخال baseline واحد تحديدا من 93/104 إلى 92/103 نصياً في المرشح، لا تغيير رسالة/عقد backend ولا استثناء. لا CI مستقل بعد؛ بعد نجاح/دمج #360 ثم ACC-08 افصل هذه الدفعة في PR مستقل. baseline الفعلي المدمج ما زال 94/105 إلى أن تُدمج الدفعات الموثقة.


## توقف تحقق الدمج بسبب تغير main — 2026-12-29 01:35 UTC

- main انتقل بعد #355 من `cb4b721982cd5943305827635834b7bb64e58fd1` إلى [`2f2cac541bb9e0b392dfe49516e548972eda0655`](https://github.com/AhmadKabawa/my_accounting_software/commit/2f2cac541bb9e0b392dfe49516e548972eda0655)، عبر commit `5a36ec2ed766acb5c3868999c65bbc91bfcafeba` ودمج محلي. المقارنة تظهر إزالة ملفات POS Counter واختباراته وأدلة التصميم وصفحة نظرة المخزون، وتغييرات في inventory_keys وkey_registry والمسارات. تاريخ #352 والفرع الأصلي باقيان محفوظين. لم يثبت أن التراجع مقصود، لذلك **لا تعكسه أو تستبدل شجرة main دون توضيح المالك**.
- [#356](https://github.com/AhmadKabawa/my_accounting_software/pull/356) نجح [CI 52422534373](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52422534373) بالكامل، لكن الرأس متفرع 3 أمام/4 خلف main الحالي، وmergeable=false. #357 فشل [CI 52422725483](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52422725483) في shard 1 بسبب انتهاء مهلة 12 دقيقة (`Run test shard`)، دون فشل اختبار محدد ظاهر في log. #358 و#359 و#360 اجتازت CI على رؤوسها القديمة، لكن جميعها mergeable=false بعد تغير main. لا دمج اعتماداً على هذه النتائج؛ يلزم حسم قرار الكاشير أولاً، إعادة دمج الفرق المستقل لكل دفعة مع main الفعلي والحفاظ على اختيار المالك، ثم CI كامل جديد بالتتابع. لا تعديل SQL حي أو عقد مالي أو تنسيق، لا حذف/force-push، ولم تُفقد الفروع. أُبلغ المالك وطُلب توضيح هل التراجع مقصود.
