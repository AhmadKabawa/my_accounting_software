# V2 Finance Balances — A6 Specification

## Scope
Read-only finance balances for parties and financial accounts. Route: `/finance/balances`. No SQL, migrations, direct writes, or changes to B-owned features.

## Verified read contracts
- `v_party_balances`: `party_id, party_name, party_type, is_customer, is_supplier, currency_id, currency_code, total_debit, total_credit, balance, last_entry_date`; invoker view over parties, roles, currencies and append-only `party_ledger_entries`.
- `v_financial_account_balances`: `financial_account_id, name, type, branch_id, currency_id, currency_code, balance, total_in, total_out, last_transaction_date, is_active`; invoker view over currencies, financial_accounts and financial_transactions.
- Both are read-only projections. No client writes or locally synthesized accounting values.

## Hard safety constraints
1. Never aggregate across currencies. Currency identity is `currency_id`, not display code alone.
2. An absent row is not a zero balance. Render no-data/—, never synthesize zero.
3. Show source-provided debit and credit for parties; show source-provided total_in and total_out for financial accounts.
4. Do not display a net balance until its sign/expression is explicitly documented and accepted. For now net = — with a visible explanation.
5. Use Decimal/Money abstractions; no double arithmetic.
6. Branch access must fail closed and use authoritative access data from `get_my_access`; no guessed branch list or client-only filtering.
7. Do not infer party-level branch visibility from `party_ledger_entries` because its documented schema has no branch_id and `v_party_balances` has no branch_id. This is a backend contract blocker for branch-scoped access.
8. The `v_financial_account_balances` projection does include branch_id; still require a verified branch-access contract and server-side filter.

## Blocking backend gaps
- B-75 remains open: expression/sign semantics for `v_party_balances.balance` are not documented.
- Neither the documented view schema nor B-75 establishes a branch-safe party aggregate for a user with restricted branch access.
- The financial-account view's `balance` sign/expression is not documented either. `total_in/total_out` may be shown as reported, without relabeling as debit/credit.
- No implementation may guess these meanings or bypass RLS.

## UI behavior
- Party balances: group/list by party and currency; show total_debit and total_credit exactly as returned; net field shows “—” plus reason until contract is fixed. Hide data entirely when safe branch scope cannot be proven.
- Financial accounts: filter by authorized branch IDs server-side; show total_in/total_out and currency; net field “—” until sign contract is fixed. No unauthorized account row.
- Preserve pagination/order server-side. Stable tie-breakers include IDs.
- Read permissions are determined by the existing access contract, never by a hard-coded role name.

## Acceptance gates
- Repository tests for field decoding, decimal preservation, currency separation, absent-row semantics, and pagination.
- Cubit tests for loading/error/empty states, access not-ready, branch-scope fail-closed, and no cross-currency reduction.
- Widget tests at 360/600/900/1200, RTL/LTR, light/dark.
- CI Analyze + all five test shards + gate must pass on one SHA before A7 begins.
- Live JWT/RLS and branch-scope acceptance remains a manual/backend verification requirement; CI does not prove it.
