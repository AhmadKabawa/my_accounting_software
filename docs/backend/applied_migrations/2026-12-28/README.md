# ترحيلات مشروع الاختبار — 2026-12-28

المشروع `mgtkjmkaydqrugvhplci`، سجل Supabase مؤكد قراءة فقط من الفرع `integration/b10-b11-c1-c2-d1@fd685ce`. لا تُعد التطبيق؛ الإنتاج لم يمس. حالة SQL المختبر أدناه مبنية على نتائج الاختبار التي أكدها المالك/الأدلة السابقة، لا تشغيل جديد لاختبارات التعديل. تحقق اتصالنا من الأسماء والإصدارات والتواقيع ومنح authenticated وعدم منح anon للـRPCs الجديدة. REST/JWT غير متحقَّق لجميع البنود.

| الترحيل / version | الدوال والكائنات | الصلاحيات | حالة الاختبار |
|---|---|---|---|
| [53_party_statement](migrations/53_party_statement.sql) / `20261228203531` | party_statement | parties.view / accounting.view / finance.view / reports.view؛ نطاق الطرف | SQL مختبَر؛ REST/JWT غير متحقَّق |
| [54_stock_adjustments](migrations/54_stock_adjustments.sql) / `20261228201313` | save_stock_adjustment, stock_adjustment_balances, stock_adjustment_movements, post_stock_adjustment | inventory.adjust؛ costs.view للتكلفة؛ قراءة الحركة بحسب صلاحيات العقد | SQL مختبَر؛ REST/JWT غير متحقَّق |
| [55_payroll_month_page](migrations/55_payroll_month_page.sql) / `20261228203503` | get_payroll_month_page | صلاحيات ونطاق get_payroll | SQL مختبَر؛ REST/JWT غير متحقَّق |
| [55b_payroll_month_page_ambiguity_fix](migrations/55b_payroll_month_page_ambiguity_fix.sql) / `20261228203517` | get_payroll_month_page (qualified columns) | نفس 55 | SQL مختبَر؛ REST/JWT غير متحقَّق |
| [56_finance_document_lists](migrations/56_finance_document_lists.sql) / `20261228203600` | get_deferred_expense_page, get_fx_revaluation_page | صلاحيات ونطاق دوال القراءة الأصلية | SQL مختبَر؛ REST/JWT غير متحقَّق |
| [56b_reorder_levels_additive](migrations/56b_reorder_levels_additive.sql) / `20261228203618` | v_reorder_levels (لا يغير v_low_stock) | inventory.view + warehouse scope؛ SELECT authenticated/service_role | SQL مختبَر؛ REST/JWT غير متحقَّق |
| [60_stock_transfer_draft](migrations/60_stock_transfer_draft.sql) / `20261228201432` | save_stock_transfer_draft | inventory.transfer؛ نطاق المستودعين | SQL مختبَر؛ REST/JWT غير متحقَّق |
| [61_purchase_return_draft](migrations/61_purchase_return_draft.sql) / `20261228201631` | save_purchase_return_draft, draft_request_id, guard_purchase_draft_refund, trigger | purchasing.return + costs.view؛ نطاق الفاتورة والفرع | SQL مختبَر؛ REST/JWT غير متحقَّق |
| [72_pos_drawer_financial_movements](migrations/72_pos_drawer_financial_movements.sql) / `20261228002912` | posting routines + private count snapshot | صلاحيات العمليات وPOS scope | SQL مختبَر؛ REST/JWT غير متحقَّق |
| [73_org_pos_terminals](migrations/73_org_pos_terminals.sql) / `20261228203929` | org_pos_terminals, org_pos_cashiers, org_pos_save_terminal, org_pos_set_assignment, org_pos_set_terminal_status + guards/policies | pos.manage + operable branch؛ users.manage مستقل | SQL مختبَر؛ REST/JWT غير متحقَّق |
| [74_pos_shift_expenses](migrations/74_pos_shift_expenses.sql) / `20261228131546` | own-shift context, post expense, scoped list | CASHIER/ACCOUNTANT؛ own shift scope | SQL مختبَر؛ REST/JWT غير متحقَّق |
| [75_pos_shift_history](migrations/75_pos_shift_history.sql) / `20261228133147` | shift history, X/Z projections | POS branch/shift scope | SQL مختبَر؛ REST/JWT غير متحقَّق |
| [80_pos_collection](migrations/80_pos_collection.sql) / `20261228134558` | POS debt collection | POS collection scope | SQL مختبَر؛ REST/JWT غير متحقَّق |
| [90_d1_reports](migrations/90_d1_reports.sql) / `20261228203832` | get_d1_report, erp.d1_cashier_for_sale | reports.view؛ costs.view للتقييم والربح | SQL مختبَر؛ REST/JWT غير متحقَّق |
| [91_employee_atomic_create](migrations/91_employee_atomic_create.sql) / `20261228204101` | create_employee_atomic, erp.employee_create_requests, RLS/index | hr.view + hr.manage + parties.view؛ parties.manage لخلق شخص؛ branch | SQL مختبَر؛ REST/JWT غير متحقَّق |
| [92_list_server_sorting](migrations/92_list_server_sorting.sql) / `20261228204319` | get_product_cost_page_sorted, list_pricing_rules_sorted, get_cost_adjustment_batches_sorted | صلاحيات دوال المصدر؛ authenticated EXECUTE، anon ممنوع | SQL مختبَر؛ REST/JWT غير متحقَّق |

**فروق النص:** 60 يكرر TRANSFER_VERSION_CONFLICT في detail؛ 61 يقرأ التكلفة من v_purchase_items_costs لا الأعمدة المحجوبة ويستخدم record (id, quantity). النسختان هما النص المسجل (NOTIFY بدلاً من غلاف المعاملة اليدوي). 55b و56b و91 و92 مستخرجة كما هي من schema_migrations. 56b إضافة فقط؛ النسخة السابقة التي كانت تستبدل v_low_stock محفوظة كمرجع غير مطبّق.

**الاختبارات والرجوع:** الملفات في tests وrollbacks؛ 55b يشترك في rollback 55 (إزالة RPC). لا rollback متاح لـ91 و92 ولا يُفترض أن يكون الحذف آمناً مع طلبات الموظفين المسجلة. اختبارات البنية الجديدة لـ55b/56b/91/92 غير مختبرة في هذه المهمة؛ لا تعدّها اختبار REST أو سلوك.

**غير مطبّق:** 13/14 عن قصد، 62 مؤجل. [سجل التحقق](../../MIGRATION_VERIFICATION_2026-12-28.md).

## الأدلة السابقة (72، 74، 75، 80)
# POS drawer movements

Migration `72_pos_drawer_financial_movements` was registered in the connected Supabase test project as `20261228002912`. The workspace migration is a copy of the registered SQL with the explicit transaction wrapper used for manual execution.

| File | Purpose |
|---|---|
| [Migration](migrations/72_pos_drawer_financial_movements.sql) | Attribute eligible ledger entries during posting and require a fresh blind count after drawer activity changes. |
| [Rollback](rollbacks/72_pos_drawer_financial_movements_rollback.sql) | Restore the prior routine definitions and remove the private count snapshot. The ledger remains append-only. |
| [Reproduction](tests/72_pos_drawer_financial_movements_repro.sql) | Pre-migration evidence. Opening cash 100 plus a posted payout of 10 still produced an expected amount of 100. |
| [Regression](tests/72_pos_drawer_financial_movements_tests.sql) | After applying the migration, use a single transaction ending in rollback on the approved test project. |
| [Historical review](reports/72_pos_drawer_unlinked_movements_report.sql) | Read-only query of unlinked cash movements on configured POS cashboxes. |

The regression passed before deployment in a rollback transaction and again against the registered migration. It covers shared drawers, expense and journal reversal, S65 review, receipt and payment vouchers, payroll payments and advances, bank transfers, and stale counts with changed and restored net cash. Another rollback transaction verified that the rollback restores the original definitions of all four modified routines.

Existing open-shift count attempts created before this migration require a fresh count. Cash movement counts are private to the server. An unlinked historic entry is a review candidate because current terminal configuration alone cannot establish historic shift ownership.

## POS shift expenses — migration 74

**Applied only to the owner's approved Supabase test project**, version `20261228131546`. The registered migration statement matched the source byte-for-byte (including BEGIN/COMMIT). Do not reapply it on this project. Production untouched.

| File | Purpose |
|---|---|
| [Migration](migrations/74_pos_shift_expenses.sql) | Own-open-shift context, atomic post and scoped expense list. |
| [Rollback](rollbacks/74_pos_shift_expenses_rollback.sql) | Drop the four newly installed functions; rollback rehearsal restored them. |
| [Original parameterized tests](tests/74_pos_shift_expenses_tests.sql) | Historical contract and added owner/closed-shift cases. |
| [Executed acceptance](tests/74_pos_shift_expenses_acceptance.sql) | Real database, synthetic rollback-only drawer and actors using existing CASHIER/ACCOUNTANT roles. |

Acceptance passed before installation (migration + test in one rolled-back transaction) and again after registered installation. Authenticated SQL role exercised actual expense INSERT/RETURNING, posting, journal, attribution, retry and list; this is **not external JWT/HTTP or Flutter UI acceptance**. See [verification](reports/74_pos_shift_expenses_verification.md).

## POS shift history — migration 75

Applied to approved test project only, version `20261228133147`, exact registered SQL verified. Do not reapply. [Migration](migrations/75_pos_shift_history.sql), [rollback](rollbacks/75_pos_shift_history_rollback.sql), [original tests](tests/75_pos_shift_history_tests.sql), [executed acceptance](tests/75_pos_shift_history_acceptance.sql), [verification](reports/75_pos_shift_history_verification.md). Actual authenticated SQL-role acceptance passed before and after deployment; no durable fixtures. X/Z and branch permissions verified at database projection level, not physical printing.
