# Integration impact — finance/financial_accounts

1. Related tables and relationships: B payments/opening, account, source, currencies, branches, cashbox_accounts, bank_accounts, gl_accounts, B, financial_transactions; S37.
2. Select active, readable records with local lookup; compound source creation in its own route, no QuickCreateLauncher for compound source.
3. /finance/accounts; related routes only where registered on vscode; B links pending until A9. Preserve caller state where return selection is expected.
4. Core AppDataView/ListPageTemplate/EntityPicker, shared IApiClient, SortCriteria, PostgrestValue, Money, translated errors; no cross-feature repositories.
5. Use server access snapshot; enforce role permissions and branch operate for writes, branch view for display; fail closed; RLS final guard.
6. Database uniqueness/FK/CHECK from field coverage; validate before write, no invented global uniqueness. 23505 mapped. No mutation of ledger, balances, currency source.
7. Server search, page, count, sorts and contextual filters; no local page aggregation. Balance view read only where underlying permission allows; no synthetic zero.
8. Deactivation only, no deleting existing master data; source attribution immutable conservatively. Explicit reload after any operation. No other-role automatic deactivation.
9. No new RPC needed for single row writes in documented scope. Missing verified live contract is NOT_VERIFIED; do not write Supabase or add SQL/migrations.
10. Model/data/cubit/UI four widths × RTL/LTR × brightness, permission denial and last request wins. CI; owner tests JWT/ERP16/financial account linkage and RLS; B S37-AC1, rest NOT_VERIFIED.
