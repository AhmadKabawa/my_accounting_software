# POS final backend verification — 2026-12-27

Target: nominated experimental Supabase project. Base: 235eb2055. No credentials, real user IDs or production records are stored in this report.

## Deployment and direct SQL evidence

- Preflight: PostgreSQL 17.11, no public POS RPCs and no private POS tables. The five finance view definitions matched the 57 rollback baseline; the cash reconciliation unique index matched. The FX branch-scope 56 and base-currency override were already present. The independently pending document-list and reorder-level migrations are not POS dependencies and were not applied.
- Applied `57_pos_cashier.sql` literally via Supabase migration API (success true), then schema reload. Verified 23 public POS RPCs, 12 policies, 7 triggers and 2 private RLS tables matching the reported migration inventory.
- Applied `58_pos_final_cashier.sql` after rollback-only execution and role tests (success true), then schema reload. Final query: 27 public POS RPCs, four new authenticated-only RPCs; no anon execute. 58 rollback was exercised inside a transaction ending in rollback: 23 prior POS RPCs, zero new RPCs inside the reverted schema; final live state remains 27.
- Finance integrity: row counts and hashes over all rows in five financial views and seven financial tables matched before and after each migration and rollback-only test. After TEST seeding, the two preexisting financial account balance rows still match exactly; the only additional account balance row is TEST, with zero balance, receipts and payouts. All other fingerprints still match.
- TEST seed validated with rollback then committed: one TEST bank financial account attached only to an empty terminal bank configuration, no financial transactions for it; TEST product with four published active combinations, barcode and prices. No artificial stock or opening inventory entry was created, so the TEST matrix has zero available stock; disable available-only to view it. Two active cash accounts, four approved FX records and one credit customer already existed; they were not replaced. No permanent test identities or ledger movements created.

## Tests

| Test | Result |
|---|---|
| 57 contract assertions | Passed |
| 57 payment-plan assertions (two currencies, cross-currency change, missing rate, historical rate, insufficient drawer) | Passed |
| 57 blind journal | Passed |
| 57 customer company balance | Passed |
| 57 complete original integration suite, using rollback-only TEST cashier/other cashier and terminal, existing priced stock, approved FX and credit customer | Passed; SQL returned “57 complete suite passed” |
| 58 migration + rollback-only role test | Passed |
| 58 deployed role test, including exact barcode match, product grouping, variant matrix, categories, per-currency customer aggregates and manager/accountant balances | Passed; SQL returned “58 TEST real roles: cashier, manager, accountant, other branch and no shift passed” |
| 58 rollback rehearsal, rolled back itself | Passed |
| TEST seed validation / after-state query | Passed |
| Dart targeted repository/model tests and original model regression | Passed, GitHub Actions run 52144013660 |
| Actual external PostgREST HTTP with real login JWT, concurrent multi-request timing and printer/physical device | Not run |
| Company setting trade name real customer value, actual bank-card checkout and tax-rate assignment | Not tested; no invented trade name or tax was entered |

All SQL test invocations ended in ROLLBACK; original blind-journal/customer scripts are fragments wrapped in explicit BEGIN/ROLLBACK. The full 57 suite used its source unchanged except the transient fixture preparation and final success SELECT. SQL roles used actual CASHIER, MANAGER, ACCOUNTANT permission assignments, SET LOCAL ROLE authenticated and request.jwt.claims; generated users and fixtures rolled back.

CI: [targeted backend run 52144013660](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/52144013660). Full Flutter CI was cancelled on that commit; check later integrated run independently. A passing targeted workflow does not imply full CI acceptance.

## Frontend integration contract

Use typed `PosRepository.catalogProducts`, `productVariants`, `catalogCategories`, `shiftBalances`, `typedCustomerContext` if convenient; legacy raw rows/rpc remain supported. For a selected variant resolve the authoritative existing POS lookup with the exact product/variant identity and chosen price list/currency; do not construct warehouse or sale-line price from the new seven-column projection. The existing frontend's PosKeys.serviceNotActivated is used for POS PGRST202 after merge. Existing basket storage and UUID serialization were left untouched. Live visibility is for pos.manage or accounting.post + branch access; the shift's own cashier is always denied. Receipt trade_name originates from GLOBAL COMPANY_TRADE_NAME and may be null; preserve separate branch_name. No data migration changes any historic frozen receipt. 
