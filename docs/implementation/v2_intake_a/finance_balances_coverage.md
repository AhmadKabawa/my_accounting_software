# A6 Finance Balances — Field Coverage

| Source | Field | Use | State |
|---|---|---|---|
| v_party_balances | party_id | Stable identity | Documented |
| v_party_balances | party_name, party_type, is_customer, is_supplier | Party label/type | Documented |
| v_party_balances | currency_id, currency_code | Currency grouping | Documented |
| v_party_balances | total_debit, total_credit | Display exact source totals | Documented |
| v_party_balances | balance | Net display blocked; sign/expression absent from contract | BLOCKED |
| v_party_balances | last_entry_date | Last movement metadata | Documented |
| v_financial_account_balances | financial_account_id, name, type | Account identity | Documented |
| v_financial_account_balances | branch_id | Server-side branch scope | Documented |
| v_financial_account_balances | currency_id, currency_code | Currency grouping | Documented |
| v_financial_account_balances | total_in, total_out | Display exact source totals | Documented |
| v_financial_account_balances | balance | Net display blocked; sign/expression absent from contract | BLOCKED |
| v_financial_account_balances | last_transaction_date, is_active | Metadata/filter | Documented |

## Not covered / blockers
- Branch-scoped party aggregation: view and ledger schema expose no branch_id; fail closed until backend supplies a branch-safe contract.
- Party balance sign: B-75 open.
- Financial account balance sign: undocumented.
- No absent-row-to-zero conversion; no cross-currency summation.
