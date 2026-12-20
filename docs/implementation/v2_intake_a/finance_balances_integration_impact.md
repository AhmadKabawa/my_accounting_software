# A6 Finance Balances — Integration Impact

- Additive finance feature only; proposed route `/finance/balances`.
- Read-only access to `v_party_balances`, `v_party_balances_by_branch` and `v_financial_account_balances`; no table writes, RPC writes, migrations, or SQL.
- No B-owned files changed.
- Existing `get_my_access`/AccessCubit is the only authorization source. Unknown/not-ready access fails closed.
- `v_financial_account_balances.branch_id` enables server-side filtering only after authoritative allowed-branch IDs are available.
- A-76 now scopes ledger SELECT and both party views to visible branches plus general entries. Use `v_party_balances_by_branch` for explicit branch breakdown and label legacy aggregate access-scoped, not company-wide. Keep restricted-user totals hidden until required REST/JWT scope verification; no client filtering can repair aggregate leakage.
- Signs documented: party debit − credit (positive owed to us), financial account IN − OUT (positive available); render — when scope/row unavailable.
- A6 is not eligible to proceed to A7 until its code/tests and full CI are green; REST/JWT scope acceptance remains distinct from SQL simulation.
