# خطة تطوير Skills وCore والحراس — مقترح للمراجعة
مرجع [الأسباب](MASTER_ROOT_CAUSE_SKILLS_CORE_TEMPLATES_AUDIT_2026-12-28.md) و[القوالب](PROPOSED_SCREEN_TEMPLATE_BLUEPRINTS_2026-12-28.md). لا تعديل فعلي للمهارات أو القواعد أو الكود.

## 1. تطوير دورة العمل الحالية دون استبدالها
| المرحلة | الإضافة المقترحة | المخرج |
|---|---|---|
| P0 | تثبيت ref وقدرات التشغيل وعقود البيئة | evidence manifest |
| P1 | تصنيف كل route/section، مراجعة screen-spec حسب النوع | Brief |
| P1.5 | layout-architect وux-review للمركب، مراجعة ui-ux-pro-max استشارياً لكل شاشة | مخطط وحالات وتعارضات |
| P2 | core-usage ثم core-change عند فجوة مثبتة | قرار reuse/extend/defer |
| P3 | screen-builder يتحقق من query/editor/state/backend contracts | تنفيذ وفق الوصفة |
| P4 | تحقق حسب القدرات، اختبارات فشل وصلاحيات وأداء | نتائج فعلية |
| P5 | ui-review ومراجعة UX عند انطباقها | إصلاحات محدودة وإعادة تحقق |
| P6 | pre-pr-review يراجع الدليل والـregistry والاستثناءات | PR draft |
| P7 | learn-from-mistake يقترح قاعدة/حارس ولا يغيرهما تلقائياً | سجل قرار |

## 2. قالب Brief مقترح قابل للنسخ
- Route / ref / owner / type / recipe / independent sections.
- مهمة المستخدم وsuccess flow، بدائل وفشل واستئناف.
- جدول الحقول: type، source، required، default وسببه، permission، validation، currency/date.
- جدول القدرات: yes/no/why، Core API، owner، query contract.
- Layout: ترتيب القراءة، desktop/mobile، RTL/LTR، theme، keyboard.
- State: initial/refresh/empty/no-results/denied/error/partial/pending/conflict.
- Data: scope، search/filter/sort/paging، aggregation، stable ID، cancellation/revision.
- Mutation: atomic/partial، idempotency، version، retry/reconcile، audit، irreversible actions.
- Backend: migration/RPC/view/RLS/grants، حالة النشر حسب البيئة، tests.
- UX reference: توصية متوافقة أو تعارض يحتاج قراراً، لا تجاوز لقواعد المشروع.
- Acceptance: tests + manual/CI evidence حسب القدرة؛ غير المتحقق صريح؛ لا صور إلزامية.
- Exceptions: owner approval، scope، reason، expiry/review؛ registry link.

## 3. مسؤوليات المهارات
build-screen منسق لا يكرر كل قاعدة؛ screen-spec يحدد العقد؛ layout-architect يحدد الترتيب والاستجابة؛ screen-ux-review يراجع التدفق؛ screen-builder يطبق؛ core-usage يثبت API؛ core-change يملك توافق API واختبارات؛ pre-pr-review قراءة فقط؛ learn-from-mistake يقترح منع التكرار. ui-ux-pro-max استشاري لا يعلو على النظام. تحديث المصدر الحاكم أولاً ثم روابط المهارات؛ لا نسخ موازية في .claude.

## 4. سجل أفكار Core (ليست APIs معتمدة)
| Workstream | مستهلكون محتملون | أصغر تجربة / قبول |
|---|---|---|
| Lookup adapters | Inventory, HR, POS | fromSource وrehydration؛ قياس payload، لا فقد barcode/matrix |
| Effective access scope | Accounting, Inventory, Payroll | تغير غير مؤثر لا يعيد الطلب؛ تغير صلاحية يمسح القديم |
| Query stats | Inventory, Accounting, Catalog | count مطابق للفلاتر، لا تكرار بلا سبب |
| Loading state | CRUD, POS, Detail | refresh يحفظ layout والبيانات المصرحة؛ لا stale cross-scope |
| Document lifecycle | Transfers, Counts, Purchasing | guard واحد، draft/posted، فشل حفظ واضح |
| Pending operation | POS, Payroll, Finance | timeout بعد commit ثم restart لا يكرر حركة |
| Conflict contract | Accounting, Employees | version mismatch يظهر conflict ولا overwrite |
| Hierarchy composition | Accounting, تصنيفات إن ثبتت | keyboard/search/expand، لا إجبار CRUD |
| Dashboard composition | Finance, Reports | metric definition، scoped aggregate، حالات مستقلة |
| Navigation context | Product/Party details, Payroll | deep link/back آمن، breadcrumb حقيقي |
| Export/print | Reports, POS | snapshot وصلاحية، retry لا يكرر transaction |
| Form semantics | Editors, Settings | widths/tokens وvalidation؛ reuse الموجود أولاً |

## 5. حراس واختبارات مقترحة
| Gate | ما يمنعه | آلية |
|---|---|---|
| Format | التحايل على حدود الأسطر | dart format --output=none --set-exit-if-changed lib test بعد baseline |
| Architecture | بدائل Core غير معتمدة | AST/import rules بعد جرد الاستثناءات، لا regex أعمى |
| Registry | شاشة بلا تصنيف/Brief | مطابقة route registry وrecipe/exception |
| Query | فلترة بعد paging أو stale | fake remote وعدّ الطلبات، race A/B/A |
| Layout | overflow/RTL/keyboard | widget tests 360/600/900/1200، themes |
| Mutation | duplicate/partial/conflict | timeout-after-commit، retry/restart، concurrent writes |
| Access | cross-branch leakage | JWT مباشر وRLS على clone مع أدوار مختلفة |
| Readiness | merge بلا نشر عقد | manifest SHA/env/migration/RPC/grants/test/rollback |
| Money | جمع عملات أو رصيد وهمي | decimal/rounding/snapshot وreconciliation |
| Documentation | تضارب القواعد | روابط ومصدر حاكم وحدود الأسطر، مراجعة قرار |

الحارس الجديد يحتاج baseline وتحديد الاستثناءات وموافقة؛ لا تعطيل حارس قديم لتسهيل الترحيل. لا تشغيل SQL إنتاجي. لا فرض screenshots.

## 6. مراحل التنفيذ
A: اعتماد القرارات وتحديث سجل traceability لكل finding. B: format/registry/readiness وحالات الأمن والذرية الحرجة. C: lookup/access/query/loading بعد baseline. D: pilot ثلاث شاشات (قائمة مخزون، مستند تحويل، شجرة حسابات) ثم عملية رواتب/POS لاستعادة الطلب. E: ترحيل تدريجي حسب المخاطر، PR مستقل لكل Core change، توافق وrollback. F: تدقيق بقية الأقسام وقياس النتائج.
مؤشرات النجاح: عدد طلبات فتح/بحث/refresh، bytes، زمن first useful content، نسبة الشاشات المسجلة، اختبارات scope/duplicate/conflict الناجحة، عدد الاستثناءات المفتوحة. سجل baseline قبل تحديد أهداف رقمية؛ لا ادعاء بتحسن غير مقاس.

## 7. نموذج سجل قرار
ID / source finding / evidence SHA / rule at implementation / API available / root cause confidence / owner layer / alternatives / decision / approval / tests / migration / rollback / status. حالات proposed, approved, implemented, verified, deferred. لا إغلاق finding لمجرد إضافة وثيقة.
حدود: لم تُراجع جميع المهارات والحراس أو تنفيذ اختبارات؛ الخطة اقتراح مبني على عينة وتقارير سابقة، لا تغيير ملزم.
