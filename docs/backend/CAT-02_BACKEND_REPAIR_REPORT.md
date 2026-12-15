# CAT-02 Backend Repair Report — 2026-12-15

## Scope and branch

- Working branch: `fix/cat02-backend-integrity`, created from the inspected `vscode` head `e936b4b464a0de8782189212f7711b6baff4508b`.
- Target: Draft PR to `vscode`; no merge or push to `vscode`.
- Database: test Supabase project `mgtkjmkaydqrugvhplci` only. No production project was modified.
- No Flutter SDK was run locally. GitHub Actions is the required Flutter verification path.

## Implemented

### B-49 / product draft creation

- Verified `public.create_product_draft` remains SECURITY INVOKER and requires `catalog.manage`.
- Added an authenticated-role acceptance test for atomic draft creation, rollback after a later category FK failure, server-generated model code, and permission denial.
- Test passed; fixtures rolled back.

### B-57 / atomic full product save

- Kept the existing `public.save_product_definition_full` SECURITY INVOKER contract.
- Added deferred variant-option integrity checks so a variant and its option values can be written in one transaction, while incomplete final state is rejected. Direct helper probing is gated to `catalog.manage` or `masterdata.manage`, while trusted `service_role` jobs remain supported.
- Added a B-57 integration acceptance test: a valid variant inserted before an invalid barcode is rolled back with the entire full-save RPC; a complete variant with its required option value succeeds.
- Test passed using `SET LOCAL ROLE authenticated` and JWT claim settings; fixtures rolled back.

### Required variant option integrity

- Enforces that every stored option set belongs to the product's product type.
- Enforces one selected value for every required product-type option set.
- Rejects inactive option sets/options and protects existing variants when option master data or product-type mappings change.
- Deferred triggers intentionally validate at transaction end to preserve B-57 atomic behavior.
- Baseline before installation: 43 variants, 2 product-type option-set mappings, 0 required mappings, 0 variant option values. No existing rows were rewritten.

### B-63 / all-branch usage status

- Added `public.get_product_variant_usage_status(bigint)`, returning only `variant_id` and `is_protected`.
- Checks non-zero inventory balances, purchase/sales invoice and return items, stock adjustments, stock movements, transfers, discount targets, and cost adjustments.
- Deliberately has no branch or warehouse filter. It uses SECURITY DEFINER only to perform the cross-branch existence check despite branch-scoped RLS; it requires an authenticated `catalog.manage` caller, uses an empty search path, and returns no document or financial details.
- SQL acceptance passed for stock protection and permission denial. A distinct cross-branch user and actual PostgREST HTTP/JWT role matrix remain unverified.

### Batch barcode preflight

- Added `public.find_barcode_owners(text[])`, SECURITY INVOKER, `catalog.manage`, authenticated only.
- Supports up to 500 values, trims/deduplicates, and returns only matching barcode ownership fields.
- The global unique barcode constraint remains the final concurrency-safe authority; this RPC is preflight, not reservation.
- SQL acceptance passed for existing, duplicate, whitespace, missing, and empty inputs.

### Pricing rules / PR #207 finding

- The connected test database already has a complete write/read RPC contract: `save_pricing_rule`, `get_product_rule_assignments`, and `get_product_applicable_rules`.
- SQL acceptance passed for two price-list lines, two target types, actual product applicability, and denial without `pricing.manage`; all test rule data rolled back.
- The claim that the database lacks multi-line/multi-target writes is stale for this project. The `InMemoryPricingRulesRepository` and `PricingRulesBackendConfig.useFake = true` found in PR #207 are an app-layer DI/repository integration issue. That UI feature diff is not in the inspected `vscode` baseline and was not merged or changed here.

## Database migrations applied to test project

1. `cat02_variant_option_integrity_usage_status`
2. `fix_variant_option_integrity_trigger_dispatch`
3. `restrict_variant_option_integrity_probe`
4. `guard_variant_deactivation`
5. `allow_trusted_variant_integrity_calls`
6. `cat02_batch_barcode_owner_preflight`

The initial option-integrity migration exposed a shared-trigger field-name bug during the first test; it was corrected in a separate follow-up migration before the acceptance suite passed. The separate migration preserves an auditable history.

## Security review notes

- New usage-status RPC: SECURITY DEFINER warning is expected and documented because the check must see all branches; it has explicit authentication/permission checks, fixed search path, minimal boolean-only output, and no anon/service_role EXECUTE. The internal boolean helper and trigger function are also SECURITY DEFINER but have no API-role EXECUTE grants; they exist only to enforce the same check on direct updates.
- Batch barcode RPC is SECURITY INVOKER.
- Existing four SECURITY DEFINER cost views remain unchanged per the documented D10 decision.
- The broader Supabase advisor still reports existing SECURITY DEFINER RPCs and the disabled leaked-password protection setting. These are not safe to bulk-convert or silently change as part of CAT-02; each requires its own authorization/behavior review.
- `erp.product_model_code_counters` RLS-without-policy finding is in the internal `erp` schema and was not exposed or changed.

## Remaining work / not claimed complete

- Actual PostgREST HTTP/JWT tests for B-49/B-57/B-63 and the full manager/auditor/cashier permission matrix.
- Flutter integration for `get_product_variant_usage_status` and `find_barcode_owners`; the UI must consume the new RPCs.
- PR #207's fake repository must be replaced by a real adapter to the existing pricing RPCs when that UI feature is integrated.
- Server-side allocation for generated variant SKU numeric suffixes is still open; the unique constraint remains the final guard.
- Persisting `variant_name_source` (manual/generated) is still open because the current UI contract does not yet send it.
- P14 variant-cell selection, P15 physical label printer verification, visual review, and PRICE-3 market-cost behavior are outside this backend patch.
- CI is not declared green until GitHub Actions finishes on the Draft PR head SHA.
