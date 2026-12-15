# CAT-02 P7/P8 — implementation closeout and remaining gates

Updated: 2026-12-15  
PR: #208 — `feat/cat02-variants-barcodes-shell`

## Implemented in this branch

### P7 — variants

- Direct-open loading of product identity/type, persisted product colors and their component SKU codes, product sizes, all persisted variants, and active units.
- Latest P5/P6 preview slices overlay the direct-open database baseline; later preview changes update draft names/SKUs without overwriting manual draft edits.
- Axis-based N2 generation dialog (colors × sizes, all selected by default), existing/reactivation preview, and a 200-combination guard. Cell-level matrix selection remains P14 scope.
- Stable SKU construction, manual overrides, local duplicate detection, persisted-ID mapping after B-57, 14-field variants preview slice, and P7 step status.
- Global SKU preflight is an authenticated GET against `product_variants` using one PostgREST `in.(...)` batch. The data model records SELECT RLS as available to authenticated users and a global UNIQUE constraint on `sku`; a failed preflight blocks generation and is retryable. B-57's unique constraint remains the final authority.
- Required `product_type_option_sets.is_required=true` is read for the product type. Since this section cannot yet assign `variant_option_values`, generation is blocked with a localized explanation rather than creating incomplete variants.
- Saved non-empty names and saved non-null units are protected; the latter can only be filled when NULL. The last selected unit for new variants is stored locally.

### P8 — barcodes

- Factory and internal barcode drafts, manual symbology override, GTIN/UPC-E checks, CODE128/CODE39 validation, HID/manual input normalization, and pending internal generation through B-57.
- Draft variants are addressable through temporary references; barcode payloads use the documented `variant_temp_id` contract and map IDs/generated values after B-57.
- Global owner preflight is fail-closed. Both the factory-entry dialog and scan-add mode block assignment when ownership cannot be checked; scan-add also reports an already-owned value rather than silently adding it.
- Primary/internal uniqueness, inactive entries, barcode preview slice, and P8 step status are maintained locally.

### CI defects fixed after run 10553

The first completed run exposed regressions in the SKU placeholder contract, UPC-E detection, partial-axis variant creation, saved-name protection, default switching, barcode symbology validation, and UI architecture limits. These were fixed, tests were added, and the variant generation and barcode entry widgets were split to satisfy the presentation file-size gate.

## Remaining work and why

| Item | Status | Importance | Why it remains |
|---|---|---|---|
| Latest full Flutter CI | Pending run 10654 at the latest recorded commit | Critical | Do not merge until Analyze and all five full-test shards pass. Any new failures must be read from logs and fixed. |
| Live B-57 PostgREST/JWT verification | Not verified | Critical | Backend documentation confirms SQL/rollback tests, but explicitly leaves HTTP/JWT and ERP16 authorization tests open. This environment has no verified test identities/session to assert authenticated MANAGER and read-only behavior. |
| Production RLS / cross-role access | Not verified | Critical | `product_variants` and `barcodes` are documented as readable under RLS, but real JWT role behavior still needs HTTP tests. Do not infer this from SQL-only tests or a mocked IApiClient. |
| Safe deactivation of saved variants | Fail-closed in UI | High | No approved all-warehouse usage/read contract is exposed to this section. Deactivating a variant without checking inventory and historical references could orphan business workflows. Backend must provide a catalog-readable usage status or approve the exact checks before enabling deactivation. |
| Required variant option values | Detected and generation blocked | High | `product_type_option_sets` can mark option sets required, and B-57 supports `option_values`, but this P7/P8 slice has no editor for assigning those values. Add that editor under its owning work item before allowing generation for those product types. |
| SKU suffix preflight edge case | Final DB guard remains | Medium | The preflight batch checks the generated base SKUs. If a collision forces a numeric suffix that is itself already occupied, B-57's global unique constraint will reject the save. A second suffix-range lookup or a dedicated server-side availability contract would remove this rare retry path. No unapproved RPC was invented. |
| Barcode owner lookup batching | Functional, not batch-optimized | Medium | The current owner preflight is performed per submitted barcode and resolves the owning variant separately. A multi-barcode batch endpoint/query can reduce round trips if barcode entry volume warrants it; the global unique constraint remains authoritative. |
| Manual-name provenance | Client-only flag | Low | The schema persists `variant_name` but has no `is_manual` column. The saved name itself is preserved, so no migration is needed for current behavior; provenance across reloads would require an explicit backend field/decision. |
| P14 cell-level matrix | Not part of this PR | Planned separately | P7 intentionally provides axis selection and an explicit combination generator. Per-cell enable/disable, row/column toggles, and the responsive matrix belong to P14 and must not be pulled into P7. |
| P15 label printing and physical printer checks | Not part of this PR | Planned separately | P8 prompt excludes printing; P15 owns the browser label template. HID and physical printer behavior require real-device verification and are not proven by widget tests. |

## Verification boundaries

- The CI run previously examined (#10553) failed; its source/test failures were corrected. The latest run (#10654) was queued/in progress at the time of this update and is not claimed green.
- No local Flutter/Dart execution was performed; GitHub Actions is the validation authority for this repository.
- No database migration, direct table write, production data change, or live PostgREST/JWT claim is made by this UI PR.
- No pricing-owned files were changed.
- PR #208 remains Draft and must not be merged until the critical gates above are closed.
