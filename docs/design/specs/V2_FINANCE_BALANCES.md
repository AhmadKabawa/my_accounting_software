# V2 Finance Balances — A6 Specification

## Scope
Read-only finance balances for parties and financial accounts. Route: `/finance/balances`. No SQL, migrations, direct writes, or changes to B-owned features.

## Documented read contracts — A-76 applied, SQL simulated; REST/JWT NOT_VERIFIED
- `v_party_balances`: `party_id, party_name, party_type, is_customer, is_supplier, currency_id, currency_code, total_debit, total_credit, balance, last_entry_date`; invoker view over parties, roles, currencies and append-only `party_ledger_entries`.
- `v_financial_account_balances`: `financial_account_id, name, type, branch_id, currency_id, currency_code, balance, total_in, total_out, last_transaction_date, is_active`; invoker view over currencies, financial_accounts and financial_transactions.
- `v_party_balances_by_branch`: `party_id, party_name, party_type, currency_id, currency_code, branch_id, total_debit, total_credit, balance, last_entry_date, entries_count`; invoker, RLS-scoped; NULL = general, -1 = known source anomaly (super admin only).
- All are read-only projections. No client writes or locally synthesized accounting values.

## Hard safety constraints
1. Never aggregate across currencies. Currency identity is `currency_id`, not display code alone.
2. An absent row is not a zero balance. Render no-data/—, never synthesize zero.
3. Show source-provided debit and credit for parties; show source-provided total_in and total_out for financial accounts.
4. Party net = debit − credit (positive owed to us, negative owed by us); account net = IN − OUT (positive available, negative deficit). Do not display unverified scope; show — with visible reason.
5. Use Decimal/Money abstractions; no double arithmetic.
6. Branch access must fail closed and use authoritative access data from `get_my_access`; no guessed branch list or client-only filtering.
7. A-76 now applies branch scope on ledger SELECT through the source document; the legacy aggregate shows only visible branches + general entries. Label the result as access-scoped, never company-wide; use the branch projection for explicit breakdown. No client-only repair.
8. The `v_financial_account_balances` projection does include branch_id; still require a verified branch-access contract and server-side filter.

## Backend status and remaining acceptance
- A-76 is applied and SQL-simulated; sign and branch scope are documented in [backend API](../../backend/SUPABASE_API_INTEGRATION.md). Real REST/JWT branch acceptance remains a prerequisite to enabling previously hidden restricted-user totals. Unknown source types require authorization review before adding new ledger sources.
- B-75 save RPC is separate; A6 is read-only. No implementation may guess meanings or bypass RLS.

## UI behavior
- Party balances: group/list by party and currency; show total_debit and total_credit exactly as returned; net field uses the documented sign only once scope is verified. Hide data entirely or show — with reason when safe scope cannot be proven.
- Financial accounts: filter by authorized branch IDs server-side; show total_in/total_out and currency; net uses the documented IN − OUT convention once access scope is verified. No unauthorized account row.
- Preserve pagination/order server-side. Stable tie-breakers include IDs.
- Read permissions are determined by the existing access contract, never by a hard-coded role name.

## Acceptance gates
- Repository tests for field decoding, decimal preservation, currency separation, absent-row semantics, and pagination.
- Cubit tests for loading/error/empty states, access not-ready, branch-scope fail-closed, and no cross-currency reduction.
- Widget tests at 360/600/900/1200, RTL/LTR, light/dark.
- CI Analyze + all five test shards + gate must pass on one SHA before A7 begins.
- Live JWT/RLS and branch-scope acceptance remains a manual/backend verification requirement; CI does not prove it.
