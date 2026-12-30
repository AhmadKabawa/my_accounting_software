# Test migration ledger export

Source: `supabase_migrations.schema_migrations` in the approved test project `mgtkjmkaydqrugvhplci`. Each SQL file contains its single registered statement verbatim. Treat these files as historical evidence; the ledger already contains these versions.

| Test version | Registered migration |
|---|---|
| 20261229041245 | [95_b37_internal_helper_acl](migrations/95_b37_internal_helper_acl.sql) |
| 20261229041531 | [96_b37_fx_views_invoker](migrations/96_b37_fx_views_invoker.sql) |
| 20261229042015 | [97_b37_cost_read_scope](migrations/97_b37_cost_read_scope.sql) |
| 20261229044732 | [98_b37_posting_cost_redaction](migrations/98_b37_posting_cost_redaction.sql) |
| 20261229044910 | [99_b37_inventory_draft_scope](migrations/99_b37_inventory_draft_scope.sql) |
| 20261229045124 | [100_b37_expense_payment_scope](migrations/100_b37_expense_payment_scope.sql) |
| 20261229045446 | [101_b37_finance_reconciliation_scope](migrations/101_b37_finance_reconciliation_scope.sql) |
| 20261229160543 | [102_b37_pos_shift_balance_scope](migrations/102_b37_pos_shift_balance_scope.sql) |
| 20261229161423 | [103_b37_period_session_helper_acl](migrations/103_b37_period_session_helper_acl.sql) |
| 20261229161716 | [104_b37_price_detail_scope](migrations/104_b37_price_detail_scope.sql) |
| 20261229162128 | [105_b37_price_resolver_scope](migrations/105_b37_price_resolver_scope.sql) |
| 20261229164703 | [112_category_max_depth](migrations/112_category_max_depth.sql) |
| 20261229165524 | [113_color_identity_hue](migrations/113_color_identity_hue.sql) |
| 20261229191046 | [115_adm_access_atomic_save](migrations/115_adm_access_atomic_save.sql) |

Rollback and behavioral acceptance require the original baseline and independent evidence. This export did not execute the archived statements or establish production readiness.
