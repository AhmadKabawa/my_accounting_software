# التحقق المرحلي — 2026-12-29

**البند 0 غير مغلق.** الهدف الوحيد: `mgtkjmkaydqrugvhplci` (test vaude store with claude). نقطة البداية `main@fb6e544ae8c29bf95fb4c257872bcbb98e5ec2cf`: [Flutter CI #15937](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52437754479) نجح (Analyze، Chrome، خمسة أجزاء، CI gate؛ targeted skipped by design). لم يُشغّل SQL من CI؛ جميع الاستدعاءات المباشرة لمشروع الاختبار؛ دفعة البند 0 لم تطبق ترحيلاً جديداً؛ طبق 93 لاحقاً على الاختبار فقط. لم يُمس الإنتاج أو Flutter. نتائج النجاح أعادت sentinel بعد ROLLBACK؛ لا دليل REST/JWT في البند 0؛ B-61 تحقق عبر HTTP في الدفعة اللاحقة.

| البند | نسخة سجل Supabase | SQL | REST/JWT | النقص |
|---|---|---|---|---|
| 53 party statement | 20261228203531 | ناجح | غير متحقق | JWT حقيقي |
| 54 stock adjustments | 20261228201313 | ناجح وفق العقد الحي؛ عدم تطابق SQLSTATE | غير متحقق | stale version وSTOCK_CHANGED هما P0001 لا ERP22؛ الأول details ثابتة والثاني JSON variant_ids. الاختبار يتحقق من SQLSTATE وdetails لا sqlerrm. |
| 55 payroll month page | 20261228203503 | ناجح: رفض دون هوية | غير متحقق | أدوار متعددة |
| 55b ambiguity fix | 20261228203517 | ناجح: status sort بحساب مخوّل | غير متحقق | أدوار متعددة |
| 56 finance lists | 20261228203600 | ناجح: رفض دون هوية | غير متحقق | happy path متعدد الأدوار |
| 56 reorder levels | غير موجود بهذه التسمية | فشل الأصلي P0004 zero balance missing | غير متحقق | 56b أدناه هو المطبّق |
| 56b additive | 20261228203618 | ناجح: اختبار العقد الإضافي | غير متحقق | v_low_stock القديم لا يعرض زوجاً بلا رصيد؛ v_reorder_levels يعرضه. لا تعديل للـviews. |
| 60 transfer draft | 20261228201432 | ناجح: stale details + edit + duplicate | غير متحقق | JWT حقيقي |
| 61 return draft | 20261228201631 | ناجح: replay, edit, duplicate, stale, source cost; persisted cost checked after reset role | غير متحقق | PUR-04 ليس مغلقاً |
| 73 org POS | 20261228203929 | ناجح | غير متحقق | JWT حقيقي |
| 90 D1 reports | 20261228203832 | نجحت assertions الأصلية بعد إعداد fixture تاريخي اصطناعي؛ الاختبار الأول 42704 (settings مفقودة) | غير متحقق | لم نختبر posting RPCs أو الحالات الإضافية في tests.md |
| 91 employee atomic | 20261228204101 | ناجح: ACL، security definer، p_request replay/conflict، رفض فرع غير صالح ودون هوية | غير متحقق | التزامن وصلاحيات مستخدم حقيقي محدود وrollback لم يختبرا |
| 92 sorting | 20261228204319 | ناجح: ACL، مفاتيح مسموحة ومرفوضة، cursor validation، عدم الهوية | غير متحقق | تحقق ترتيب صفحات فعلية وrollback وأدوار متعددة |

## مراجعة 91/92

91: SECURITY DEFINER مع search_path فارغ، auth.uid + hr.view/hr.manage/parties.view وparties.manage للإنشاء، require scope عبر can_access_branch(true)، قفل advisory على actor + request، payload conflict ERP22/EMPLOYEE_REQUEST_CONFLICT. جدول erp.employee_create_requests عليه RLS ودون SELECT لـauthenticated. لا تعدّل السجل أثناء rollback دون قرار؛ ملف التراجع يحمي السجل غير الفارغ.

92: get_product_cost_page_sorted INVOKER مع auth.uid وcosts.view، p_sort = updatedAt/productName، لا null. list_pricing_rules_sorted DEFINER مع require_perm(pricing.manage,costs.view)، p_sort = priority/name أو null للترتيب السابق. get_cost_adjustment_batches_sorted DEFINER مع date/product، cursor matching، يعتمد على erp.visible_cost_adjustments؛ helper ليس قابلاً للاستدعاء المباشر من authenticated. تم اختبار رفض هوية مفقودة، ليس تدقيقاً كاملاً لـB-37.

### بصمات حية (md5 normalized prosrc)، ACL
| التوقيع | md5 | DEFINER | anon | authenticated |
|---|---|---|---|---|
| `erp.visible_cost_adjustments()` | `c9db8909200ff5c01b2d31392c372095` | true | false | false |
| `save_purchase_return_draft(bigint,jsonb,jsonb)` | `d54f2104737215f2cb46df957a9cedfb` | false | false | true |
| `save_stock_transfer_draft(bigint,jsonb,jsonb)` | `59bd2595dfe135b3423f24f7214487f9` | false | false | true |
| `create_employee_atomic(uuid,bigint,bigint,text,text,text,text,date,boolean)` | `c8df4e5b89ffdbd977bc5380514b5d18` | true | false | true |
| `list_pricing_rules_sorted(text,bigint,text,integer,integer,text,boolean)` | `f4c074952acd3f147d5a4421806e6985` | true | false | true |
| `get_product_cost_page_sorted(text,bigint,integer,integer,boolean,text)` | `a7fcd1d2de8064da6af1168868e58818` | false | false | true |
| `get_cost_adjustment_batches_sorted(bigint,timestamp with time zone,timestamp with time zone,integer,text,boolean,bigint,timestamp with time zone,bigint)` | `6c10e93f301d5d214734a522a527de62` | true | false | true |

تم حفظ نصوص 55b و56b و60 و61 و91 و92 المستخرجة من ledger. لم تُنفّذ ملفات rollback 91/92 ولم يجر اختبار MD5 إعادة الإنشاء؛ لا CREATE OR REPLACE على قاعدة الاختبار في هذه الدفعة. انقطع اختبار rollback المشترك لـ91/92 قبل استلام نتيجة؛ تحققت بعده من بقاء الدوال الأربعة والجدول (كلها true). لا أدعي نجاح dry-run.

## أثر على Flutter (لا تعديلات)
- `test/features/inventory/adjustments/count_repository_test.dart`: لا تفترض ERP22 لخلاف النسخة قبل توحيد العقد؛ تحقق details وJSON variant_ids.
- `test/features/inventory/transfers/transfer_repository_test.dart`: ERP22/details=TRANSFER_VERSION_CONFLICT.
- `test/features/purchasing/returns/return_repository_test.dart`: قراءة التكلفة المصرّح بها من view؛ لا تُزل مانع الخصم قبل اختبار PUR-04.
- اختبارات payroll status sort: منع regression للغموض في أسماء الأعمدة؛ اختبارات reorder الجديدة توجّه إلى v_reorder_levels.
- اختبارات HR: p_request replay/conflict؛ اختبارات الفرز: whitelist والاتجاه والصفحات.

## المتبقي قبل B-61
90: نجحت assertions الأصلية بعد تجهيز fixture معزول ثنائي الفروع والعملات. إعداد التاريخ الاصطناعي بواسطة administrator داخل المعاملة فقط مع تعطيل triggers مؤقتاً وإعادتها قبل assertions بدور authenticated؛ لا يُعد ذلك اختبار posting RPCs. لم تُطبّق هجرة جديدة. 54: توحيد عقد SQLSTATE عند تغيير الخادم بعد تحقق baseline، وعدم وصف P0001 بأنه ERP22. 91/92: تحقق rollback دون فقد بيانات، أدوار حقيقية وpaging. نتائج البند 0 موثقة، والبنود التي لا تغطيها الاختبارات تبقى مفتوحة؛ انتقل العمل إلى 93 وفق ترتيب المهمة بعد الاختبار والتوثيق. كان PUR-04 وبقية البنود لم تبدأ عند إعداد تقرير البند 0؛ انظر تحديث 94 أدناه.

## أسئلة المالك المفتوحة
أسئلة البنود المؤجلة في المهمة الأصلية لا تزال مفتوحة. هل تريد توحيد 54 إلى ERP22 مع details ثابتة (تغيير عقد الخادم، وليس مجرد تعديل test) قبل إغلاق البند 0؟

## متابعة CI
- main #15938: success.
- PR #363 Flutter CI #15940: shard 2 failed solely because `docs/backend/BACKEND_REQUESTS.md` grew from 796 to 798 lines. Fixed by integrating the verification link/status into the existing introduction; no test/baseline change. Await next CI.

## B-61 — 93 applied and verified
| البند | الترحيل | SQL | REST/JWT | المتبقي |
|---|---|---|---|---|
| B-61 | `20261229034714` | PASS preflight + post-apply | 38/38 PASS | سؤال V8 مستقل؛ لم نختبر التزامن في جلستين |

[عقد 93 وقرار المالك](applied_migrations/2026-12-29/93_B61_CONTRACT.md)؛ [JWT matrix](JWT_MATRIX_2026-12-29.md). ACL/hash verified, reload schema sent, test fixtures removed. CI #15942 shard 2 passed after the docs-size correction; remaining shards were in progress when this report was authored.

## PUR-04 — migration 94 applied, SQL verified
- Test-only ledger version `20261229040319`. Guarded baseline, full 8-scenario integration before/after apply, rollback dry-run explicitly restored 4 original bodies and removed the new quote/map, 14 live/file normalized hashes and ACLs match. [Contract and Flutter handoff](applied_migrations/2026-12-29/94_PUR04_CONTRACT.md).
- HTTP/JWT 53/53 pass; concurrent posting overlapping 2.549s: one 200, other 400/ERP22/PUR04_RETURN_QUANTITY_EXCEEDED; exact refund allocation and duplicate rejection confirmed. Cleanup all targeted fixtures verified. Legacy pre-94 orphan identity remains owner decision; Flutter handoff pending. No production change.

- CI #15944 and push #15943 for B-61: success. CI #15946 for first 94 commit: Analyze passed; full shards in progress when checked. No Flutter code changed.
