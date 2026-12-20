# A6 Finance Balances — Field Coverage

| Source | Field | Use | State |
|---|---|---|---|
| v_party_balances | party_id | Stable identity | Documented |
| v_party_balances | party_name, party_type, is_customer, is_supplier | Party label/type | Documented |
| v_party_balances | currency_id, currency_code | Currency grouping | Documented |
| v_party_balances | total_debit, total_credit | Display exact source totals | Documented |
| v_party_balances | balance | debit − credit within visible scope | Documented A-76; REST/JWT pending |
| v_party_balances | last_entry_date | Last movement metadata | Documented |
| v_party_balances_by_branch | party_id/name/type, currency_id/code, branch_id, total_debit/credit, balance, last_entry_date, entries_count | Same sign; explicit branch breakdown, NULL general, -1 known-source anomaly | Applied INVOKER; SQL simulated |
| v_financial_account_balances | financial_account_id, name, type | Account identity | Documented |
| v_financial_account_balances | branch_id | Server-side branch scope | Documented |
| v_financial_account_balances | currency_id, currency_code | Currency grouping | Documented |
| v_financial_account_balances | total_in, total_out | Display exact source totals | Documented |
| v_financial_account_balances | balance | IN − OUT | Documented A-76; REST/JWT pending |
| v_financial_account_balances | last_transaction_date, is_active | Metadata/filter | Documented |

## Not covered / blockers
- A-76 implemented branch-scoped ledger and branch view and documented both sign conventions. Real restricted-branch/no-branch REST/JWT acceptance remains; keep unsafe display hidden until verified. No company-wide label for access-scoped totals.
- No absent-row-to-zero conversion; no cross-currency summation.
