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

## Variant entry redesign

`PurchaseEntryDialog` is a scoped transaction editor beneath the existing composite document. The catalog click, invoice barcode and re-entry use the same opener. `showTransactionDialog<PurchaseInvoiceForm>` and `EntityEditor` own the modal width, scroll, draft-discard confirmation, save state and fixed action/footer. A successful local apply replaces the staged product lines through the existing guarded caller. The atomic invoice draft write is still the separate invoice footer action.

```text
Wide:   [Product name + invoice currency]
        [Scope + count + quantity / cost] [Receiving warehouse + scan]
        [Expanded matrix and optional per-SKU receiving controls]
        [Edited-variant summary] [Cancel] [Add to invoice]
Narrow: [Product] → [Warehouse + scan] → [Scope / values]
        → [Variant details and receiving overrides] → [Fixed actions]
```

- Required identity and scope: product name, active variant count from the completed paged read, color/size and SKU where choosing a specific variant, invoice currency, and scoped receiving warehouses. The reference contract has quantity per variant and cost per unit, with no alternate unit label or conversion.
- Required layout: Core Card/FormSection, picker, field row, MatrixController/AppMatrixEditor and shared footer. Use the actual modal content width for optional two-column alignment. The detailed matrix keeps the full content width and uses its stock layout and disabled-cell behavior.
- Required workflow: show all/color/size/SKU targeting and an effective count before filling, allow quantity/cost separately or together, expose undo and per-variant editing, and disclose warehouse overrides separately with existing values visible. Keep sequential input and one vertical scroll on phone. Scan/lookups remain scoped and typed.
- Required states: distinct loading, no active variants, access denial, isolated reference retry, fill validation and failed local apply. Confirm leaving dirty edits. The invoice retains staged lines on local cancellation and failed draft persistence. The current checks control cost precision, valid positive cost, quantities, FX and permissions.
- Capabilities: fixed summary and responsive alignment Yes. Secondary submit, allocation, print/export, attachments, extra lookup, invoice posting, currency conversion and document CRUD No, as the operation only stages verified product rows. The invoice's registered document and read-only index classifications apply. No exception.
- Advisory review: retain existing touch targets, direction-aware reading order, visible focus, and wrapping at large text sizes. Keep secondary disclosure below the rapid-entry controls. No discretionary owner decision is needed for these reversible layout choices.

## Evidence plan

Check catalog paging and missing photos, scope counts, isolated fills, unavailable combinations, invalid inputs, undo and the existing five-variant editor. Check Arabic and English, wide and narrow layouts, light/dark, barcode entry and draft preservation via Flutter CI. Hardware and production data are outside the test fixtures.
