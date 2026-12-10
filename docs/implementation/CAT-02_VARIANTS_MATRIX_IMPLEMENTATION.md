# CAT-02 — Variants matrix and saved-row editing

Branch: `feat/cat02-variants-barcodes-ux`

## Implemented UI contract

- `AppMatrixEditor` is the primary creator for variants. Rows are product colors;
  columns are product sizes. When an axis has no options, a single
  `No color` / `No size` axis is shown.
- Every missing combination starts disabled. Enabling a cell creates one local
  draft row and fills the SKU layer with `ProductSkuGenerator`; the cell value
  remains editable.
- A combination already represented by a persisted variant starts locked.
  Locked matrix cells are read-only and cannot be disabled. The controller's
  persistence lock clears pre-save undo history so a save cannot be undone into
  an editable persisted cell.
- The matrix controller is reconciled with Cubit changes without rebuilding
  its axes on every cell edit. Discarded draft cells return to disabled state;
  persisted rows become locked after a successful save.
- The selected selling unit is picked above the matrix through
  `LookupFieldSpecs.unit` / `LookupSinglePickerField` and copied to new
  combinations.
  Draft rows may override their unit individually. A selected matrix unit is
  not retroactively copied into existing rows.
- The summary list does not repeat the full editor inside each card. Selecting
  one row opens the shared editor through `showAppFormDialog` / `AppFormDialog`
  (responsive dialog on desktop and full-height sheet on mobile). The editor
  writes to the product draft immediately; its Done action closes the editor,
  while the product-level save bar persists the changes.

## Field edit policy

| Field | New draft | Persisted variant |
|---|---|---|
| Color | Editable | Locked (variant identity) |
| Size | Editable | Locked (variant identity) |
| SKU | Editable | Locked until explicit warning confirmation |
| Name | Editable | Editable only when persisted name is empty |
| Selling unit | Editable | Editable only when persisted unit is NULL |
| Default | Editable | Editable |
| Active | Editable | Editable; deactivating also clears default |

The row editor uses `LookupFieldSpecs.unit` and
`LookupSinglePickerField` backed by a local `LookupPickerCubit.fromItems`
for units. Size edits use `LocalLookupPickerField`. Color is displayed in the
row editor but changed through the matrix only: color preview entries may have
temporary string IDs before B-57 maps them to database IDs, while
`CatalogLookup` is integer-ID based. No synthetic ID conversion or direct
`AppEntityPicker` usage is introduced in the feature.

## B-57 / database evidence checked

Read-only inspection was performed against Supabase test project
`mgtkjmkaydqrugvhplci` on 2026-12-09:

- `save_product_definition_full(bigint,timestamptz,jsonb)` updates a supplied
  existing variant by both `id` and `product_id`; the update assignments
  include `sku`, `variant_name`, `unit_id`, `size_id`,
  `product_color_id`, `is_active`, and `is_default`.
- New variants are inserted; variants omitted from the list are not deleted.
  Deactivation is represented by `is_active=false`.
- `product_variants_sku_key` is a global unique index on `sku`.
- `product_variants_product_id_variant_key_key` is unique on
  `(product_id, variant_key)`; `trg_pv_variant_key` recomputes the key only
  on INSERT or UPDATE OF `size_id, product_color_id`.
- `trg_guard_discount_target_ref` runs BEFORE DELETE only. B-57 does not
  delete variants, so editing the listed fields does not invoke that guard.
- `barcodes.variant_id` references `product_variants.id` with ON DELETE
  CASCADE. B-57 updates the existing variant row without changing its ID, so
  barcode associations remain attached.
- B-57 clears existing defaults before applying a payload that selects a new
  default, then applies the chosen default. The client sends both sides of a
  default switch when both rows are in its loaded state.

Therefore CAT-02 keeps color and size fixed for persisted variants, permits
safe name/default/active updates, and permits filling a missing unit only.
Changing a saved SKU is exposed only after a warning confirmation; the global
unique constraint remains the final authority and a conflict rolls back B-57.

## Explicit verification limits

- The database inspection above is read-only against the test project. It is
  not a PostgREST/Auth JWT test and does not prove behavior on production.
- SKU uniqueness conflicts, RLS authorization, and B-57 rollback were covered
  by documented SQL tests; this UI branch has not yet been verified by its
  current GitHub Actions run.
- SKU generation now uses a simple product color's component code. If a
  catalog code is absent, it uses stable product/color/size identity tokens
  (`P<product-id>`, `C<product-color-id-or-temp-id>`, `S<size-id>`; `C0` /
  `S0` when an axis is absent). This prevents unrelated missing color codes
  from collapsing to the same `X` token.
- Canonical aggregation of multiple component codes for a composite color
  remains deliberately unresolved. Until that rule is approved, a composite
  color uses its stable product-color identity rather than averaging HEX or
  inventing an aggregation format. The SKU remains editable, and the global
  unique constraint remains the final authority.
- No migration, SQL write, schema change, or direct table write was performed
  for this UI work.
