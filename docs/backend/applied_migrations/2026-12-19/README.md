# سجل تسليم Backend — 2026-12-19 (A-76 / B-75 / B-73 / B-71)

**مطبَّق + مختبَر SQL مُحاكى — غير متحقَّق REST/JWT.** المشروع الاختباري `test vaude store with claude`، ref `mgtkjmkaydqrugvhplci`. الأرقام أدناه من سجل `supabase_migrations.schema_migrations` (UTC؛ بعضها 20 ديسمبر بسبب توقيت الخادم). لا تشغيل على الإنتاج. هذا أرشيف للملفات المطبقة، وليس قائمة migrations معلقة أو تعليمات إعادة تطبيق.

## الهجرات وترتيبها المثبت

| version | البند | ملف الهجرة الأصلي | اختبار SQL الأصلي |
|---|---|---|---|
| 20261219230022 | A-76 | [a76_01_branch_scoped_party_ledger.sql](migrations/a76_01_branch_scoped_party_ledger.sql) | [a76_branch_scoped_party_ledger_test.sql](tests/a76_branch_scoped_party_ledger_test.sql) |
| 20261220004030 | B-75 | [b75_01_save_party_role.sql](migrations/b75_01_save_party_role.sql) | [b75_save_party_role_test.sql](tests/b75_save_party_role_test.sql) |
| 20261220004325 | B-73 | [b73_01_document_purchase_invoice_totals_contract.sql](migrations/b73_01_document_purchase_invoice_totals_contract.sql) | [b73_purchase_invoice_totals_test.sql](tests/b73_purchase_invoice_totals_test.sql) |
| 20261220023838 | B-71 | [b71_01_block_direct_status_transitions.sql](migrations/b71_01_block_direct_status_transitions.sql) | [b71_02_status_transitions_tests.sql](tests/b71_02_status_transitions_tests.sql) |

المصدر: ملفات الفريق المسلّمة في حزمتين مع batch1_report، وتقرير تنفيذ B-71. نُقلت ملفات SQL/الاختبارات دون تعديل. لا تُعد تطبيقها على المشروع الذي سجّلها بالفعل. شغّل الاختبارات فقط على مشروع اختبار مناسب داخل معاملة كما في الملفات؛ الاستثناء النهائي المقصود يُلغي الأثر، ولا يُحسب فشلاً لمجرد كونه RAISE EXCEPTION. بعض scripts تعتمد على IDs من بيئة الاختبار كما سلّمها الفريق؛ راجع fixtures قبل تشغيلها في قاعدة مختلفة.

## القرارات المعتمدة

- A-76: تضييق p_read على ledger بالفرع، وView جديدة v_party_balances_by_branch؛ لا تغيير منطقي لـv_financial_account_balances.
- B-75: التوقيع المعتمد للـRPC save_party_role، INVOKER وRLS الحالية، وإضافة ERP33 لتعارض نسخة الطرف/الدور (ليس ERP30/31).
- B-73: العقد الحالي يُحافظ عليه؛ subtotal صافي خصومات البنود وdiscount خصم الرأس وحده. لا تعديل مالي، تعليقات فقط؛ قبول فرق التقريب ≤0.0001 × الكمية لكل بند.
- B-71: DRAFT للدفع، حارس حالة لكل الجداول الأربعة، إعادة استخدام السياق الموثوق، تضييق EXECUTE على sys_begin فقط. الحفاظ على stock_adjustments والحراس القائمة.

## الأدلة والنتائج

| البند | الاختبار المبلغ عنه | النتيجة SQL مُحاكى |
|---|---|---|
| A-76 | فرعان مقيدان، قيد عام، مصدر مفقود، مستخدم بلا دور، مدير النظام، anon | scoped كما هو متوقع؛ anon 42501؛ لا بقايا |
| B-75 | إنشاء/تحويل/تعديل، تكرار الدور/code، فشل العنوان، default، رصيد الائتمان، versions، دور supplier فقط، مدقق/anon | 23/23 PASS؛ ERP16/22/33، 23505/42501، rollback؛ لا بقايا |
| B-73 | خصم بند فقط، رأس فقط، كلاهما، كلاهما مع ضريبة؛ رفض subtotal الخام | 5/5 PASS، ERP22 للحمولة الخاطئة؛ rollback |
| B-71 | DRAFT default، INSERT/UPDATE الحالة direct، SUPER_ADMIN، no-op، تزوير GUC، RPCs 8، locks، reverse، cancel draft، adjustment guard | 119/119 PASS: 34 نجاح 00000، 69 ERP02، 8 ERP16، 4 ERP01، 3 ERP03، 1 رفض 42501؛ 22 تعداد بعد rollback كلها 0 |

B-73 مثال 10×100: subtotal=900 عند خصم بند 100، رأس 50 → المخزون والذمة/القيد 850 قبل الضريبة؛ مع tax=90 المخزون 850 والذمة/القيد 940. لا خصم مكرر. total_cost للبند ليس كلفة المخزون النهائية لأنه لا يتضمن حصة الرأس.

B-71: التجربة الأولى لتعطيل USER triggers على auth.users رُفضت 42501 بسبب المالك الداخلي، والكتالوج أظهر عدم وجود USER triggers؛ جرى فحص هذا الشرط في الملف النهائي. التجربة الثانية رفضت helper مؤقتاً، فأضيف GRANT داخل معاملة الاختبار. النسخة النهائية هي التي أعطت 119/119. REST مجهول فقط أعاد رفض schema erp (406 PGRST106) وpublic.sys_begin غير موجود (404 PGRST202)؛ ليس JWT مستخدم حقيقي.

### مطابقة read-only عند نقل التوثيق

تأكدت مباشرة من وجود versions الأربعة، policy p_read الجديدة، view invoker، save_party_role وتوقيعها/EXECUTE لـauthenticated وservice_role دون anon، ERP33، تعليق subtotal، default payments DRAFT، cardinality 4 للـtrg_b71_status_context. لا إعادة تطبيق أو كتابة قاعدة خلال هذا التوثيق.

## عقود Flutter المتبقية (ليست كوداً مُنفَّذاً هنا)

- A3: save_party_role بدلاً من POST parties ثم role/العناوين. احتفظ بـparty_updated_at/role_updated_at، أرسل expected_updated_at، ERP33 ar/en + reload. منع blind retry والإنشاء المكرر (code فريد لا يعني idempotent response).
- A3/A6/A7: v_party_balances/ledger تعكس الفروع المسموحة + العام فقط؛ لا تسمية إجمالي الشركة. View الفرع تعرض branch_id NULL عام، -1 شذوذ لمدير النظام. الطرف debit − credit (موجب الطرف مدين لنا، سالب نحن مدينون له)، الحساب IN − OUT (موجب متاح). لا جمع عملات ولا غياب صف = صفر. إظهار restricted totals بعد قبول JWT/RLS المطلوب.
- B2: صحح subtotal وheader discount وtax والحمولة، ثم فعّل خصم البند واختبره. اقرأ الإجماليات الخادمية بعد الترحيل ولا تحسب متوسط المخزون في Flutter. total_cost = صافي البند + ضريبته، stock_movements.unit_cost يمثل التكلفة الفعلية.
- B2/B3/B5/B6: حفظ DRAFT، انتقالات منفصلة عبر post_payment/reverse_payment/post_purchase_invoice/post_purchase_return/approve_transfer/ship_transfer/receive_transfer/cancel_transfer. ERP02 للتغيير المباشر؛ ERP16 للصلاحية. لا تغيير مباشر للحالة أو القيود.

## القيود والقبول الباقي

- كل الأرقام SQL مُحاكى وليست اختبار مستخدم عبر PostgREST/JWT. سكربت JWT حقيقي بالأدوار السبعة ونطاق الفروع والمستودعات والفشل مطلوب؛ لا إغلاق قبول حي أو UI.
- B-75: تنافس جلستين فعلي لم يُقَس؛ guard advisory lock مثبت. service_role يحتفظ بـEXECUTE الممنوح من default privileges على الدالة الجديدة ومساعداتها، ولا anon.
- A-76: helper ترجع -1 لمصدر معروف مفقود أو بلا فرع أو لا صلاحية؛ ELSE NULL لأي source_type غير معروف، لا CHECK خاص بالمصدر. الأنواع الحالية معروفة (PAYMENT/PURCHASE/SALE/SALES_RETURN)، لكن أي مصدر مستقبلي يجب تحديد نطاقه واختبار fail-closed. لا تغيير إضافي للقاعدة من هذا الأرشيف.
- B-71: لا RPC لعكس مرتجع شراء مرحّل؛ ترحيل مرتجع الشراء يعكس أثر الشراء الأصلي. لا اختلاق عكس/إلغاء خاص بالتعديل المباشر. post_purchase_invoice يتحقق من فرع الرأس، ولم يُضف فحص مستودع كل بند؛ قبول نطاق المستودعات ضمن REST/JWT مطلوب. لا يثبت هذا توثيق عكس المرتجع نفسه.
- B-70 وB-72 وB-74 وبقية الطلبات غير المعالَجة لا تزال بحالتها؛ B-76 للطباعة مختلف عن A-76.
- لا تعديل Dart أو تشغيل اختبار Flutter ضمن نقل هذا التوثيق. تاريخ التنفيذ السابق محفوظ في ملفات status مع تحديث عقد backend أعلى الملف.

مراجع العقد: [DATA_MODEL](../../DATA_MODEL.md)، [SUPABASE_API_INTEGRATION](../../SUPABASE_API_INTEGRATION.md)، [BACKEND_REQUESTS](../../BACKEND_REQUESTS.md)، [متبقي التكامل](../../../implementation/INTEGRATION_REMAINING.md).
