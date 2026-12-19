# A6 Finance Balances — Integration Impact

- Additive finance feature only; proposed route `/finance/balances`.
- Read-only access to `v_party_balances` and `v_financial_account_balances`; no table writes, RPC writes, migrations, or SQL.
- No B-owned files changed.
- Existing `get_my_access`/AccessCubit is the only authorization source. Unknown/not-ready access fails closed.
- `v_financial_account_balances.branch_id` enables server-side filtering only after authoritative allowed-branch IDs are available.
- `v_party_balances` lacks branch_id and B-75 leaves balance sign unspecified. Do not query/render party totals for branch-restricted users until backend supplies a branch-safe projection/contract. No client filtering can repair aggregate leakage.
- Net balance stays “—” for both view types until exact expression and sign semantics are documented.
- A6 is not eligible to proceed to A7 until its code/tests and full CI are green; blocked party view remains explicitly documented if backend contract is not delivered.
