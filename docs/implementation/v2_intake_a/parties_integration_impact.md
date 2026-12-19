# Integration impact — A3 parties

DATA_MODEL / SUPABASE_API_INTEGRATION; S12/S13/S24; planning dated 2026-12-19; no code/HTTP claims.

1. parties shares a person/company with suppliers/customers; addresses and notes are child records. Currencies/price lists read-only; purchase invoice optional note reference; ledger/v_party_balances read-only.
2. New or existing party selection inside dedicated party form; never duplicate an existing party. Supplier/customer creation from other feature uses routes and returns role id; lookups for currency/price list/invoice inside parties, no foreign feature imports.
3. Six agreed routes; /finance/statements/:partyId link pending until A7 route on vscode; purchase invoice source pending B route on vscode; text without link until then. Caller form state preserved; no quick create complex entity.
4. Reuse Core AppDataTable/FormPageTemplate/AppFormDialog/AppEntityPicker, Money and exact decimal, SortCriteria/PostgrestValue, access snapshot, localization, shared API client. No cross-feature repository or global cache.
5. Role RLS is broader than parties RLS; must honor both. parties.manage required for full creation/party changes; purchasing.create may modify supplier role/notes but not parties. parties.view necessary for reading party details. Credit/price list and toggle controls hidden from cashier. RLS is final guard.
6. unique party_id and role codes, check credit limit/currency, nonnegative terms, note status/resolved_at, one default address. No phone uniqueness assumption except out-of-scope quick_add_customer. Existing role conversion must reject duplicates and reload.
7. Search/filter/sort/count/page server-side; escape wildcards; last request wins. Server balances per currency, no local aggregation of partial page. Restricted/unavailable balances show dash, not zero.
8. Disable role, do not delete party or change status of other roles. Notes resolve/reopen. Address switching may be partially applied; reload. Failed second role insert preserves existing saved party and reuses id, no hard deletion of non-draft. No explicit hard delete of financial records.
9. Full-form atomic RPC not documented (B-75); design deterministic partial-save result + retry with preserved IDs. Existing quick_add_customer scope incompatible. No migration/SQL or backend write in this task. Confirm sign convention for v_party_balances before labeling net amounts.
10. Tests for mapping/validation/partial save/retry/duplicate/default/timestamp/read-only/permissions/server search/window and 16 widget cases; DI/routes/key registry. Acceptance JWT, ERP16, branch RLS, S13 defaults consumed by B, S24 invoice lookup, all role scenarios, no double writes. No test or CI yet for A3. Update status and PR only after code stage reaches green.
