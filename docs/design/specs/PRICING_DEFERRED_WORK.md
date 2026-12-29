# Pricing Lists and Rules — Deferred Work and Merge Gates

This document records work intentionally not included in integration PR
(`feat/pricing-lists-rules-vscode` → `vscode`). The price-list and pricing-rule
screens, server-side list behavior, validation, permissions, tests, and CI fixes
are implemented. The items below remain open and must not be interpreted as
completed functionality.

## 1. Apply and verify the database migration

**Status:** Prepared in the repository; not applied to any target database.

**Artifact:** `docs/backend/reference_migrations/09_pricing_default_price_list.sql`
(and its companion SQL test file).

**Remaining work:** A database operator must review and apply the migration to
the intended deployment environment, then run the companion SQL checks and
verify the existing data satisfies the single-default constraint and RPC/
trigger behavior.

**When:** During the database deployment for this feature, before enabling the
new default-price-list action in that environment. Do not apply directly to
production without the normal review, backup, and deployment approval process.

**Merge gate:** Confirm the target environment and migration execution/validation
result before merging integration PR. The migration is deliberately pending; this integration branch
has not applied it to production.

## 2. Verify prerequisite P-1

**Status:** Not verified. Repository issue/PR lookup did not identify an
unambiguous P-1 item or prove that it has been merged into `vscode`.

**Remaining work:** The maintainer must provide the exact P-1 issue/PR/commit
reference, or confirm the prerequisite is already merged into `vscode`.
Then verify the required schema/API contract against the actual base branch.

**When:** Before merging integration PR. If P-1 is not yet merged, merge P-1 first,
then rebase/update this feature branch and rerun CI.

**Merge gate:** Do not merge this integration branch until P-1 is identified and confirmed
present in `vscode`.

## 3. Resolve CAT-04 reference

**Status:** The CAT-04 reference was not found in the repository material
inspected while implementing this work; its authoritative acceptance criteria
could not be verified.

**Remaining work:** The maintainer/product owner should provide the canonical
CAT-04 document or issue. Compare its requirements with the implemented
price-list/rule behavior and record any required changes.

**When:** Before declaring full specification sign-off. If CAT-04 introduces
additional requirements, implement them in a follow-up PR (or update this integration branch
before merge if they are required for this release).

**Merge gate:** This is a specification traceability gap, not a known failing
CI check. Obtain explicit product-owner acceptance or the canonical reference
before treating CAT-04 compliance as verified.

## 4. Currency exchange-rate entry screen

**Status:** Implemented in the finance feature included in this integration branch.
The entry and maintenance workflow is available at `/finance/exchange-rates`.
It is no longer deferred from the combined integration scope.

**Remaining verification:** The database trigger and source-specific RLS behavior
remain unverified; see the integration deferred-work report.

## 5. Confirmed resolver limitations reflected in the UI

The implementation follows the verified current `resolve_price` behavior:
priority is ascending (smaller value wins) before scope specificity; a
price-list association does not break a priority tie; a selected rule without
cost does not fall through to another rule; `target_currency_id` is not used
by the resolver; and rounding uses `rounding_increment` or
`decimal_places`, not `rounding_method`.

These are documented behavior constraints, not unfinished UI tasks. Any change
to them requires a separate backend contract change and corresponding tests.

## 6. Product pricing tab rule-preview RPCs (Migration 11)

**Status:** Implemented and applied to the project test environment on 2026-12-12, as confirmed by the project owner. This is not deferred work for PRICE-1.

**Artifact:** `docs/backend/reference_migrations/11_pricing_tab_rule_price.sql` and its rollback-only checks. The repository retains the migration artifact for traceability; its historical filename/location does not mean the database change is still pending.

**Available RPCs:** `get_product_rule_pricing(bigint,bigint)` and `get_product_applicable_rules(bigint,bigint)`. Migration 11 also replaces the read implementation of `get_product_pricing(bigint,bigint)`; it does not replace the manual-price write RPCs.

**Implementation boundary:** Manual variant pricing remains usable independently of rule-preview results. Rule RPC failures must be isolated and surfaced as a rules-data warning; they must not hide successfully loaded manual/effective pricing.

**Verification note:** This status is based on the project owner's confirmation that Migration 11 has been applied. Do not claim that its rollback-only SQL test suite was executed unless a separate test result is recorded.

## 7. PRICE-1 manual product pricing foundation

**Status:** Implemented on `feat/pricing-manual-foundation`; not merged into `vscode`.

**Included in this branch:** Active price-list pricing is loaded independently and concurrently; a failed list does not discard other successful list results. The product tab includes a color × size price matrix built on Core `AppMatrixEditor`, grouped bulk writes through `set_variants_price`, automatic-price restoration through `clear_variants_price`, a no-price filter, a pre-save impact summary, and an optional read-only approximate display in the base currency when an approved exchange rate is available. The cost edit label and warning identify this action as an accounting cost correction.

**Verification boundary:** GitHub Actions must be green on the final branch head before this work is treated as verified. No local Flutter test/analyze result is claimed for this remote-only execution. Migration 11 is treated as applied based on the project owner's confirmation (see §6); no migration or Supabase write is run as part of PRICE-1.

## 8. Explicitly deferred / experimental pricing and cost behavior

The following capabilities are not delivered by PRICE-1 and must not be inferred from the current product pricing tab:

- **Market cost (PRICE-3):** A separate append-only market-cost observation flow is proposed in pending migrations 13/14. It is not implemented in a database until the SQL is reviewed against live function definitions, rollback checks pass, and the RPC/UI contract is verified. It never writes accounting cost or ledger entries.
- **Invoice-derived cost history:** No product-tab timeline of purchase invoice cost changes is implemented. Existing purchase posting remains the source of accounting cost updates; invoice history presentation is a separate follow-up.
- **Weighted-average cost and revaluation:** The tab may display the stored average and last-purchase cost and allows a guarded accounting correction. It does not calculate weighted-average cost, reconstruct its history, or expose a complete revaluation journal/history workflow. The correction warning notes that the server may create a revaluation entry; ledger behavior and end-to-end reconciliation still require separate verification.
- **Currency rounding parity:** Display formatting uses the shared `Money` / `MoneyRounding` path. Exact parity of `rounding_increment` and `rounding_method` with the database `erp.round_currency` implementation is not certified by PRICE-1. Treat cross-layer rounding parity as experimental until contract-level fixtures and SQL parity checks prove it.

These are follow-up items, not reasons to substitute zeros or synthetic values in the current UI. When data or an approved exchange rate is unavailable, the UI must preserve an explicit unavailable state.

## 9. PRICE-3 — market cost and rule linkage

**Status:** Repository proposal on `feat/price-3-market-cost`; not applied to Supabase and not verified against the live database.

**Artifacts:** `13_market_cost.sql`, `13_market_cost_tests.sql`, `14_pricing_rules_market_cost.sql`, and `14_pricing_rules_market_cost_tests.sql`.

Market cost is a separate append-only observation retaining input amount/currency, converted base cost, FX used, reason, actor and timestamp. A timestamp trigger updates `last_purchase_cost_at` when `last_purchase_cost` changes. Existing rows are backfilled from `variant_costs.updated_at` as approximate dates only. `average` rules continue through `resolve_cost_basis(..., 'average')`; `last_purchase` rules compare purchase timestamp and latest market observation at or before `p_at`.

**Critical application gate:** The repository does not contain the deployed source body of `public.resolve_price`, `erp.apply_purchase_cost`, or `public.set_variant_cost`. Migration 14 patches the live `resolve_price` definition by a guarded source substitution and aborts if the expected resolver call is absent; compare live `pg_get_functiondef` before applying. The timestamp trigger covers purchase posting and accounting correction without redefining those functions. The latest repository definition of `get_product_rule_pricing` is copied from Migration 11 with only the resolver call changed. `get_product_applicable_rules` remains metadata-only.

**Not verified:** SQL rollback scripts have not been run; no live schema/JWT/REST test has been performed; no server-side numeric market-cost preview RPC is included. The Flutter confirmation shows an estimate calculated from the loaded rule/FX metadata and must not be treated as the final rounded price. The market-cost area remains unavailable until the read/write RPCs are deployed.

## Merge readiness checklist

- [ ] P-1 exact reference supplied and prerequisite confirmed in `vscode`.
- [ ] Migration reviewed, applied to the intended environment, and SQL checks
      passed; deployment evidence recorded by the operator.
- [ ] CAT-04 canonical reference supplied and product-owner acceptance recorded,
      or resulting follow-up work explicitly agreed.
- [ ] Latest PR head CI remains green after any prerequisite/base update.

integration PR remains the delivery vehicle for the implemented price-list and pricing
rules UI. The migration and prerequisite checks above are deployment/integration
gates; exchange-rate entry is included in this combined integration, with its remaining database-verification work tracked in the finance deferred-work report.


## 10. Batch C — pricing interface v2 follow-up

**Status:** In progress on feat/pricing-rules-v2-c (Draft PR #200). The feature remains experimental.

**Implemented in the current branch head:**
- Manual variant-price writes now require an explicit currency ID all the way from the product dialog/matrix through the Cubit, Core product-pricing repository contract, repository implementation, and RPC data source. set_variants_price sends p_currency_id; regression tests cover the payload and Cubit propagation.
- The price-list query filters merged_into_id IS NULL at the PostgREST query boundary, so pagination and count are computed over visible, unmerged rows.
- Price-list UI labels the field as display currency, explains that it does not rewrite the currency of an existing manual price, and no longer blocks changing it because price/rule references exist. This matches the already-applied PR11 trigger, which permits changes to an active currency only.

**Implemented after the initial batch-C note:**
- Added the get_product_pricing_detail client contract, mapped its effective/manual/original currency, entry source and fixed_non_base fields, and merged them into selected product rows. Fixed non-base prices show a warning with the original amount and currency identifier.
- The RPC is not present in the repository's exported PR01–PR11 migration files or backend documentation. Its live availability could not be verified through repository access. If absent, the backend must add/document it; no migration or Supabase write was performed.

**Not yet implemented in this batch:**
- Product rule assignment diagnostics and add/remove direct-target actions.
- Pricing alerts tab and per-variant alerts.
- Unified rule/price statuses and ERP16/ERP22 handling across all new flows.
- Remaining model/Cubit/RPC tests, 360/600/900/1200 RTL coverage, and final CI verification.

**Database boundary:** No Supabase writes or migrations were run. PR11 RPCs are consumed only through the documented contracts; any missing server behavior will be recorded as a backend requirement, not implemented from Flutter.

**Verification:** Flutter is not available locally. Draft PR #200 runs GitHub Actions; the current head run is 49197673683 and was still in progress at the time this note was written. Do not treat it as green until all Analyze/test shards and the CI gate complete successfully.


## 11. Product page: rule editor opening flow (Deferred / مؤجل)

**Status:** Deferred. Implemented on `integration/pricing-ui-cat02-sales-units`; manual verification from the product page is still pending.

**What changed:** Adding a pricing rule from the product page goes through `ProductPriceRuleEditorImpl` → `showPriceRuleEditor` → `PricingRuleEditorLoader`. The dialog now opens immediately and loads its data inside it.

**Remaining work:**
- Manually verify that the dialog opens with the current product locked and the selected price list and suggested priority applied.
- Verify that the product page refreshes after saving, and stays unchanged after cancel.
- Verify the unavailable or inactive price-list case, load failure with retry, and closing while loading.
- Add a widget test for this entry path.

**When:** With the next product-screen task, before declaring this flow signed off.

**Verification boundary:** A green CI run does not cover the manual checks above. Do not mark this item as done without recorded results.
