# Catalog SQL acceptance • 2026-12-30

On approved test project `mgtkjmkaydqrugvhplci`, each SQL file below ran in a separate transaction ending in rollback. These are SQL simulations with transaction-local claims and the authenticated database role. They supply no signed JWT, HTTP, Flutter, committed replay or production evidence. The tests use active test identities selected by their role or open shift. No credentials, actor IDs, filenames or customer details are needed in the scripts.

Run each file as a complete unit on the approved project only. Scripts fail if required fixtures are absent. They use no migration replay, removal, Auth writes or Storage writes. Ordinary PostgreSQL sequences advance through rolled-back inserts and code suggestions. Do not rewind them. Read timings as individual SQL samples, including function and aggregation time, excluding network and UI time.

## Observed results

| Script | Result |
|---|---|
| `127_picker_window.sql` | PASS. A synthetic set of 105 variants matched exactly across exclusive-ID windows of 100 and 5. A barcode on the last variant, a one-ID favorite and a product filter reached that variant at limit 1. Empty favorites returned nothing. Percent was literal. Limit 101 returned ERP22 and an absent warehouse ERP16. First 100 rows took 4.806 ms and the one-row barcode query 3.638 ms. |
| `128_party_code_collision.sql` | PASS. For CUSTOMER and SUPPLIER, a manual save first took the server suggestion. The second save returned 23505 on the corresponding role-code constraint and left no party. After discarding one suggestion, a fresh code with the same editor payload saved exactly one party. OWNER returned ERP22. This tests sequential conflict handling. The lost response is modeled by discarding a result inside SQL. |
| `128_independent_suggestions.sql` | Two calls on different backend PIDs returned distinct customer and supplier suggestions. Their measured transaction work windows did not overlap. This pair does not establish a concurrency pass. Compare both wall-clock intervals and the two hashes when rerunning. |
| `129_130_price_readback.sql` | PASS for preview/resolver alignment, history and refresh. See boundary findings below. Used synthetic price inserts and updates only. The normal price writer includes a scheduled-price removal path and was not called. |
| `131_pos_catalog_parity.sql` | PASS. All 14 ordered, ten-field payloads matched the independent pre-131 reference and the null-favorites endpoint. The case set covers name, best-selling, availability, offsets 0/2/4/6, a barcode and a category. Invalid sort returned ERP22. A later favorite came first after filtering, repeated IDs did not duplicate it and empty favorites returned nothing. |
| `131_pos_catalog_window.sql` | PASS. Added 125 ephemeral published products with one variant each. A query matching that set returned all IDs in order across windows of 60/60/5. Favorites from positions 61, 121 and 125 were returned in order at limit 1 despite a duplicate input. Availability excluded these unstocked fixtures. |
| `b47_variant_matrix.sql` | PASS. A two-row variant batch through save_product_definition_full rejected a duplicate SKU and separately a duplicate generated key with 23505 on the expected constraints. Neither left the first variant. A corrected batch returned both temporary-ID mappings with generated keys, one default and nullable draft units. Covers V1, V2 and draft V16. |
| `b39_full_save_images.sql` | PASS. Tested the full-save product and color metadata paths with existing unlinked objects. A valid entry followed by a path from the wrong folder returned ERP22 and persisted neither metadata nor a revision change. The corrected save returned the expected ID mapping and empty cleanup list for each kind. Both objects remained present. |
| `catalog_role_denials.sql` | PASS. An active user without the required grants returned ERP16 on the inventory picker, code suggestion, preview, history, ordinary and filtered POS, product and color attachment and full product save. This does not isolate a user with only one of the two history permissions or a second cashier with the required permissions. |

## POS latency and comparison limits

The reference was built from the semantics of ledger version `20261227171744` (58). It groups the same protected variant helper independently and compares the complete ordered JSON arrays to deployed 131. This checks the aggregation and projection change without reinstalling old code. It cannot detect drift shared by both sides in the helper. No pre-131 execution time was measured.

| Sample | Ordinary | Filtered |
|---|---|---|
| Existing catalog, 6 published products and 50 active variants | 86.55–91.09 ms across 14 cases | 86.56–87.64 ms across 5 calls |
| 125 extra synthetic products, pages in request order | 385.45 / 298.59 / 294.13 ms | 293.53 / 298.21 / 299.75 ms |

A small favorite set showed little reduction in elapsed time compared with warm ordinary pages. The deployed helper resolves rows before the outer filter. Check realistic catalog sizes and signed end-to-end timings before declaring the latency acceptable. No threshold was assumed.

## Pricing boundaries and synchronization

- With a two-decimal list currency and zero increment, 17.23495 stored as 17.2350 and resolved to 17.24. Previewing 17.23494 yielded 17.23. Repeated target IDs returned one row. Missing current price and difference were null. The cross-currency input 1234.56795 stored as 1234.5680 and resolved to the previewed list-currency amount.
- History returned exact decimal text and both currency IDs. A price update between page reads did not change the previous page's exclusive cursor result. A validity-only edit added no displayed price change. Refresh found the new event and the new resolved amount. Limit 101 returned ERP22 with PRICE_HISTORY_SCOPE_INVALID.
- Zero, negative, null, NaN and both infinities returned ERP22. **Unresolved boundary** — 0.00001 passed the positive-input check, previewed as zero, stored as 0.0000 and resolved to zero. The amount constraint permits zero. Input 10000000000000000 returned 22003 at the numeric(20,4) conversion. Confirm whether a zero stored or resolved amount is ever valid before changing the preview and writer. Preserve the entered value on rejection. No business rule was changed.
- Refresh and interleaved writes above occurred in the same transaction. Concurrent rule/rate changes, stale Flutter results and a committed save followed by another session's read remain unverified.

## Storage and open acceptance

Catalog inspection found the product-images bucket public, with a 5 MiB limit and JPEG, PNG and WebP MIME types. The authenticated catalog.manage object policies are bucket-wide. The separate masterdata.manage insert policy names brands, categories and collections. The attachment and full-save paths validate bucket membership and entity-specific filenames. This does not establish uploader-only ownership. Confirm the intended ownership boundary before closing B-39.

Remaining evidence includes signed role and branch/warehouse checks, real upload and failure handling, an independently authorized removal exercise, V4/V13 removal semantics, actual overlapping writers and committed retries, a qualified second cashier denied another cashier's shift, Flutter stale-response suppression and product-scale load testing. No removal or orphan cleanup was attempted.

A separate read after rollback found zero probe-prefixed products and parties. The snapshot still contained 6 published products, 50 active variants, 153 price audit events, 17 bucket objects and two links each for products and colors.
