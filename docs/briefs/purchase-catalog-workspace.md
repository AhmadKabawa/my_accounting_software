# Purchase invoice workspace — Screen Design Brief

## Routes and layout

- Composite document at `/purchasing/invoices/new` and `/purchasing/invoices/:id/edit`. The existing read-only details, index and posting actions stay separate. PurchaseEntryDialog is a local transaction dialog for one product.
- Reuse AppShell, FormPageTemplate navigation guards, PosLayout and the pinned totals/save bar. On wide panes the leading catalog and trailing receipt details scroll independently. Compact panes keep the document together. Respect text scaling, RTL/LTR, touch and Core light/dark tokens.
- Product search, barcode, filters by brand/type and photo cards share the existing purchase selection path. Opening a product edits its variants together. The existing catalog wizard owns product creation and catalog permissions. The purchase route retains one unfinished document in memory for the same user and invoice route. A saved draft is reread before restoring edits, and a changed source requires review before saving.
- The receiving pane keeps grouped product lines, per-line disclosure and removal, supplier, dates, branch, default warehouse, currency, exchange rate, discount and notes. No new allocation, printing, attachment, deletion or posting actions.

## Data and permissions

- PurchaseInvoiceReferenceRepository owns paged product search with server filters, model codes, primary product images and active variants. Use the catalog URL resolver, keep missing images optional and never manufacture prices. Show loading, retry, no matches, unavailable combinations and stale request protection.
- Quantity and unit cost each use the same visible target. Choose all, one color, one size or individual active SKUs. Show the target count before applying. Empty selections affect nothing. Use MatrixController for validation, disabled cells and undo. Keep barcode increments, existing line metadata, per-variant warehouse overrides, positive cost and invoice precision.
- Preserve purchasing.create, costs.view, receiving scope, FX controls, dirty and uncertain-write guards. Never merge variants split across warehouses. Server owns final validation. No SQL, permission, accounting or posting changes.

## Evidence plan

Check catalog paging and missing photos, scope counts, isolated fills, unavailable combinations, invalid inputs, undo and the existing five-variant editor. Check Arabic and English, wide and narrow layouts, light/dark, barcode entry and draft preservation via Flutter CI. Hardware and production data are outside the test fixtures.
