# تجميع أخطاء المنظومة وخطة منع تكرارها — 2026-12-28

## 0. المرجع وطريقة القراءة

- فرع العمل: `integration/pur-b2-pos-shift-history` عند `daa7407`.
- تقارير التدقيق: `docs/audit-pricing-parties-2026-12-27` عند `f148588` (13 ملفاً)، ومرجع كودها `main@56f4de0`.
- المنهج: قراءة التقارير، وفحص نصي ومصدري لفرع الدمج. **لم يُشغّل Flutter أو الاختبارات أو Supabase، ولم أتحقق من نتيجة CI.**
- الحالة: ✔ تحققت منها على فرع الدمج · ↷ منقولة من التقرير والملف لم يتغير أو لم أعد فحصه · ? تحتاج تشغيلاً أو قياساً.
- الأولوية: **P0** يتكرر في كل عمل جديد أو يعطل الدمج · **P1** أمان ومال وسلامة بيانات · **P2** معمارية وتجربة · **P3** تحسين.
- أعدت ترقيم البادئات المتصادمة: `PP-` تقرير التسعير والأطراف (كان `P-` ويصطدم بسجل KNOWN_PITFALLS)، و`PO-` تقرير المشتريات والتنظيم (كان `INV-` ويصطدم بتقرير المخزون).
- المسارات نسبة إلى `lib/app/features/` ما لم تبدأ بـ`docs/` أو `test/` أو `.agents/`.

## 1. الخلاصة

**ما له حارس آلي التُزم به في العينة، وما ليس له حارس تكرر.** قوائم المرتجعات والتالف والورديات استعملت محرك CRUD والإحصاءات والبحث والفرز. أما حدود الطبقات فتراجعت:

| النمط (فحص نصي، عدد الملفات) | `main` | فرع الدمج |
|---|---|---|
| Presentation يستورد Data | 62 | 74 (منها 12 ملفاً جديداً) |
| Data يستورد Presentation | 6 | 7 |
| استدعاء RPC أو rows خام من Presentation | 12 | 16 (4 ملفات POS جديدة) |

الأعداد من regex وتشمل ملفات routing، فهي مؤشر اتجاه وليست حكماً على كل ملف. يثبّت الحارس في المرحلة 1 العدد الدقيق.

## 2. قبل الدمج مع `main` (P0)

| ID | المشكلة | أين | الحالة |
|---|---|---|---|
| M-01 | دمج فرع التدقيق كما هو يُفشل `docs_size_test`: ستة تقارير عدد أسطرها 209–377 والحد أقل من 150 | `docs/audits/` في فرع التدقيق؛ `test/architecture/docs_size_test.dart` | ✔ |
| M-02 | ملف Data جديد يستورد مفاتيح العرض | `finance/expenses/data/pos_expense_remote.dart` | ✔ |
| M-03 | 61 و72 و74 و75 مثبتة في سجل Supabase؛ SQL مختبَر، REST/JWT غير متحقَّق | `docs/backend/applied_migrations/2026-12-28/` | مطبق؛ REST/JWT مفتوح |
| M-04 | نتيجة CI على `daa7407` غير متحقق منها | GitHub Actions | ? |
| M-05 | تقارير التدقيق لا تغطي القيود والفترات (ACC-02/03) ولا مرتجعات الشراء والتالف وسجل الورديات | التقارير كلها | ✔ |

## 3. لماذا تتكرر الأخطاء

| ID | السبب | الدليل | العلاج |
|---|---|---|---|
| R-01 | لا حارس للطبقات داخل الميزة | `feature_imports_test.dart` يحرس بين الميزات فقط | حارس طبقات بخط أساس لا يزيد |
| R-02 | مهارات الشاشة لا تغطي البيانات والحالة. `new-feature` تحيل شاشة داخل ميزة قائمة إلى مسار الشاشة، و`ARCHITECTURE_RULES` تُقرأ فقط عند تغيير الحدود (استنتاج قوي: المرتجعات والتالف ميزات فرعية من هذا النوع) | `.agents/skills/{build-screen,screen-builder,new-feature}` و`AGENTS.md` | مهارة `screen-data-contract` |
| R-03 | حلقة التعلم مفتوحة: `learn-from-mistake` تقترح فقط، وP7 يمنع تعديل السجل أو الحارس في الرحلة | `build-screen/SKILL.md` | خطوة إغلاق إلزامية |
| R-04 | خطأ موثق تكرر في كود جديد: إعادة تحميل عند كل `AccessState` (ACC-01) ظهرت ثلاث مرات في ledger | `accounting/presentation/ledger/{ledger_list_page,journal_detail_page,period_detail_dialog}.dart` | قاعدة + اختبار عدّ طلبات |
| R-05 | وثائق حاكمة قديمة أو متعارضة | القسم 4 | تصحيح المصدر الواحد |
| R-06 | `build-screen` لا يستدعي `screen-layout-architect` ولا `screen-ux-review`، و`ui-ux-pro-max` عند الطلب فقط | `.agents/skills/` | خطوة P1.5 |
| R-07 | CI لا يفحص التنسيق؛ الأسطر الطويلة تخفي الحجم الحقيقي أمام حد 300 | `.github/workflows/flutter-ci.yml`؛ ملفات ledger | بوابة format |
| R-08 | لا قالب Core ولا عقد موحد للمستند المركب | القسم 6 | قالب عقد |
| R-09 | المعرفات متصادمة ولا سجل حالة واحد، فلا يُعرف ما أُغلق | التقارير | سجل findings ببادئات فريدة |

## 4. مشاكل التوثيق والمهارات (P0 لأنها توجّه العمل الجديد)

| ID | المشكلة | أين | الحالة |
|---|---|---|---|
| D-01 | يقول إنه لا يوجد Data → Presentation، والواقع سبعة ملفات | `docs/architecture/ARCHITECTURE_RULES.md` | ✔ |
| D-02 | وصفة الهرمية تصف `OrgScreen` بالشكل القديم، وهو الآن قائمة CRUD | `docs/ui/recipes/hierarchy.md` | ✔ |
| D-03 | المستند المركب: الشجرة والوصفة تقولان `AppPageBody`، واستثناءا INV-02 وPUR-04 يستعملان `FormPageTemplate` | `screen_type_decision.md`، `composite_document.md`، `screen_exceptions.md` | ✔ |
| D-04 | مواصفة فواتير الشراء تصف `ListPageTemplate` بدل محرك CRUD | `docs/design/specs/V2_PURCHASE_INVOICES.md` | ↷ |
| D-05 | مواصفة التنظيم تصف النسخة السابقة | `docs/design/specs/V2_ORG_REDESIGN.md` | ↷ |
| D-06 | ملاحظة عن التالف أضيفت داخل وثيقة Product Line | `docs/ui/product_line.md` | ✔ |
| S-01 | `screen-builder` ثلاث خطوات عامة بلا ترتيب تنفيذ | `.agents/skills/screen-builder/` | ✔ |
| S-02 | لا مخطط إلزامياً قبل الكود لغير القوائم البسيطة | `build-screen` | ✔ |
| S-03 | مرجع التصميم الاستشاري غير إلزامي | `ui-ux-pro-max` | ✔ |
| S-04 | قبول التحقق لا يفرض نتيجة مكتوبة لكل حالة (دون صور) | `docs/ui/visual_verification.md` | ↷ |
| S-05 | لا شاشة مرجعية معتمدة لكل نوع | الوصفات | ↷ |
| S-06 | القاعدة الواحدة موزعة على عدة وثائق | `docs/ui`، `docs/design` | ↷ |

قيود يجب مراعاتها: `AGENTS.md` فيه 115 سطراً والحد أقل من 120، فلا تُضف إليه إلا روابط. `list_page_template.md` فيه 148 من 150.

## 5. سجل الأخطاء حسب الأولوية

### 5.1 أنماط في الأعمال الجديدة (P1)

| ID | المشكلة | أين | الحالة |
|---|---|---|---|
| N-01 | أربعة ملفات POS تستدعي RPC وتحلل JSON من العرض (تكرار POS-06) | `pos/presentation/pos_shift_{expenses_page,history_page,history_detail_page,history_filters.part}.dart` | ✔ |
| N-02 | 12 ملف عرض جديداً يستورد Data | `purchasing/returns`، `inventory/damaged`، `pos` shift، `finance/expenses/presentation/pos_expense_editor.dart` | ✔ |
| N-03 | إعادة إنشاء الشاشة بمفتاح `AccessState` أو snapshot (تكرار INV-11) | `pos_shift_history{,_detail}_page.dart`، `damaged_page.dart`، `return_list_page.dart`، `return_document_page.dart` | ✔ بنيوياً |
| N-04 | `AccessCubit.load` يصدر loading بلا snapshot؛ فإذا فشل تبديل الفرع قد يزول محرر المرتجع ومسودته. التبديل نفسه محمي بتأكيد | `core/access/cubit/access_cubit.dart`، `return_document_page.dart` | ? |
| N-05 | `requestId` للمرتجع يعيش في الذاكرة فقط (نمط PAY-02): ما أثر timeout ثم إعادة فتح؟ | `purchasing/returns/presentation/return_editor_cubit.dart` | ? |

### 5.2 الأمان والمال وسلامة البيانات (P1)

| ID | المشكلة | أين | الحالة |
|---|---|---|---|
| INV-03 | كتابة حدود الطلب غير مقيدة بالمستودع في RLS | `docs/backend/applied_migrations/2026-12-28/reports/56_reorder_levels.md` | ↷ ? |
| INV-04 / W-01 | 56b ودفعة POS و90 مطبقة ومختبرة SQL؛ 62 وACC-01/02/03 مفتوحة | سجل 2026-12-28 | REST/JWT مفتوح |
| INV-07 | حفظ حدود الطلب متعدد الطلبات وغير ذري | `inventory/reorder_levels/presentation/reorder_cubit.dart` | ↷ |
| HR-01/02 | إنشاء الموظف ذري عبر 91؛ تعديل الموظف والشخص لا يزال غير ذري | `org/employees/data/employees_repository.dart` | ↷ |
| HR-03 | هوية إعادة المحاولة تضيع بإغلاق المحرر | `org/employees/presentation/employee_editor.dart` | ↷ ? |
| PAY-01 | حذف fallback 404 واستبدال pageSnapshot بنتائج RPC 55/55b؛ REST/JWT غير متحقق | `finance/payroll/data/payroll_remote.dart` | ✔ |
| PAY-02/03 | مفتاح الحركة محلي، وحدود الدفع والتسوية غير مثبتة | `finance/payroll/presentation/payroll_action_form.dart` | ↷ ? |
| ACC-03/04 | كتابة بلا شرط نسخة (تعارض صامت) | `accounting/data/accounting_remote.dart`، `presentation/mapping_editor.dart` | ↷ |
| ACC-08 | مصفوفة صلاحيات القراءة ونطاق الأرصدة غير مثبتة | `accounting_routes.dart`، `accounting_remote.dart` | ↷ ? |
| POS-01 | الوردية تتغير قبل اكتمال تحميل سياقها | `pos/presentation/pos_controller.dart` | ↷ |
| POS-04 | تبديل السلة دون رمز مراجعة | `pos_controller_tabs.part.dart` | ↷ ? |
| POS-09 | HTTP بـJWT والتزامن والطابعة غير مختبرة | `docs/backend/POS_FINAL_BACKEND_VERIFICATION.md` | ↷ |

### 5.3 وظائف معطلة أو ناقصة (P1)

| ID | المشكلة | أين | الحالة |
|---|---|---|---|
| POS-02 | المفضلة تُفلتر بعد الترقيم | `pos/presentation/pos_catalog.dart` | ✔ |
| POS-03 | لا إعادة محاولة لتحميل إغلاق الوردية | `pos/presentation/pos_close.dart` | ↷ |
| PP-01 | محرر قاعدة التسعير خارج دورة Core | `pricing/price_rules/presentation/pricing_rule_v2_editor_dialog.dart` | ↷ |
| PP-02 | ربط الأهداف مزدحم، وبلاغ بتعطل الجلب | `pricing_rule_v2_editor_sections.dart` | ↷ ? |
| PP-09 | رمز العميل والمورد يُدخل يدوياً | `parties/presentation/widgets/party_editor_fields.dart` | ↷ |
| ACC-01 | إعادة تحميل عند كل تغير صلاحيات (انظر R-04) | `accounting/presentation/accounting_screen.dart` | ✔ |
| ACC-02 | تحميل كامل الحسابات والأرصدة | `accounting/data/accounting_repository_impl.dart` | ↷ ? |
| INV-01/05، W-05 | تحميل كامل الكتالوج ومنتقيات محلية | `inventory/data/inventory_repository.dart`، `transfers/presentation/transfer_editor_page.dart`، `adjustments/presentation/count_catalog_fields.dart` | ✔ للتحويلات |

### 5.4 المعمارية (P2)

| ID | المشكلة | أين | الحالة |
|---|---|---|---|
| PO-INV-04، PP-04 | Data يعتمد على Presentation | `transfers/data/transfer_repository.dart`، `adjustments/data/count_repository.dart`، `pricing/shared/data/pricing_repository_impl.dart`، `catalog/attributes/data/…`، `catalog/products/details/publish/data/…`، `on_boarding/data/…` | ✔ |
| FIN-03/04، PO-INV-05، ORG-05 | العرض يعتمد على Data مباشرة | statements، adjustments، expenses، deferred، revaluation، payroll، inventory، employees | ✔ |
| PP-03 | RPC مباشر من العرض | `pricing/price_alerts/presentation/price_alerts_screen.dart` | ✔ |
| PP-05 | Domain يستورد Pagination من العرض | `pricing/shared/domain/pricing_repository.dart`؛ وفحص أيضاً `costs_repository.dart` وملفي pricing domain | ✔ |
| PO-INV-06 | Data التحويلات يعتمد على Data الجرد | `transfer_repository.dart` | ↷ |

### 5.5 تجربة الاستخدام والأداء (P2)

| ID | المشكلة | أين | الحالة |
|---|---|---|---|
| FIN-01/05 | بطاقة البنوك تظهر دون `BankAccess` | `finance/presentation/finance_overview_screen.dart` | ✔ |
| FIN-02 | breadcrumb المالية يشير إلى العملات | `currencies_list_config.dart`، `exchange_rates_list_config.dart` | ✔ |
| W-02، POS-07 | ومضات التحميل ومحو النتائج | Core، `pos_catalog.dart` | ? |
| W-03، ACC-06 | أدوات محلية وشجرة بلا debounce | `accounting/presentation/chart_section.dart` | ↷ |
| ACC-05/07، INV-09 | فشل جزئي يعطل الشاشة أو يعيد كل شيء | accounting، `inventory_cubit.dart` | ↷ |
| INV-02/10، POS-05، PP-12 | عدّ أو جلب مكرر | inventory، reorder، `pos_sale.dart`، party stats | ↷ ? |
| INV-06، POS-08 | حراسة وتركيب محررات غير موحد | transfer، count، `pos_close.dart` | ↷ |
| INV-08 | معاينة النسخ تجلب كل المستويات | reorder | ↷ ? |
| HR-04/05 | جلب كل الأشخاص، ونطاق موظف بلا فرع | `org/employees` | ↷ |
| PAY-04/05/06 | حالة مكررة، واختبارات سياق وأثر محاسبي ناقصة | `finance/payroll` | ↷ ? |
| PP-10/11/13/14 | بريد العميل، ازدواج العنوان، الأدوار، رحلة التفاصيل | `parties` | ↷ |
| FIN-UX-01/02/03 | كثافة إحصاءات ونقص شرح حقول | finance | ? |
| CAT-03، PP-06/08 | محررات السعر واللون والتكلفة وتحميلها خارج Core | `catalog/products/details`، pricing loaders | ↷ |

