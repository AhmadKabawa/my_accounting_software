# CAT-02 — Barcode matrix (decision and behaviour)

Branch: `feat/cat02-barcode-matrix-preview`.

## Decisions
- The color × size matrix (`AppMatrixEditor`) is the **primary editor** of each
  variant's primary barcode. The list/matrix toggle and the "preview" banner
  are removed.
- `ProductBarcodesSection` stays the single source of truth. The matrix is
  bound to it by `BarcodeMatrixBinding` (edits are written as they are made;
  changes made elsewhere rebuild the matrix).
- Cells with a variant are `locked` (variants are managed in the Variants
  tab, never disabled here). Combinations without a variant are `disabled`;
  enabling one is undone.
- Inactive variants are not loaded.
- Products without color/size axes (or with one variant) show the variant
  card directly. For matrix products the card lives under "Advanced" for one
  chosen variant: extra barcodes, barcode type, deactivate, make primary.

## Factory barcodes
- Typed in the cell. Symbology is detected: 13 digits = EAN13, 12 = UPC,
  8 = EAN8, anything else = CODE128. EAN13 is the default for retail.
- 8/12/13-digit values must have a valid GS1 check digit; otherwise the cell
  is flagged, the value is not applied and saving is blocked.
- A barcode is unique across the whole system (inactive rows included).
- Replacing a saved primary deactivates the old row and adds the new one as
  primary (no delete). An unsaved primary is simply dropped.
- Owner (internal) barcodes: "Apply → generate" marks empty cells; the backend
  generates the value inside `save_product_definition_full` (B-57).

## Not in this change
- Creating variants from the UI (variants generator, selling unit per variant,
  SKU per variant saved through B-57 `variants`) — next patch.
