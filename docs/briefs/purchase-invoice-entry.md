# Screen Design Brief — purchase invoice entry and posting

Routes `/purchasing/invoices/new` and `/:id/edit`; composite document. Step one saves a draft (`rpc_save_purchase_invoice`, header and lines in one transaction). Step two posts it on the details screen after confirmation.

Access: branch operate + `purchasing.create` to write, `costs.view` to see and type costs, `purchasing.post` to post. Warehouses come from the access snapshot, limited to the invoice branch or central.

Entry: pick a product, then set quantity, cost and warehouse, each at product (default), color, size or variant level. Excluded variants and zero quantities produce no line. Re-entering a product keeps line id, discount and tax for the same variant and warehouse. A product split over warehouses is not re-entered.

Core: FormPageTemplate, AppFormDialog, CoreEntityPickerField, AppChipSelect, AppDatePickerField, FormFieldRow, AppCollapsible, StickySummaryBar, AppEmptyState.

Capabilities: search only inside pickers; no filters, sort, paging, bulk actions or export. Missing product or supplier opens its own screen; the unsaved new invoice is kept in memory.

States: loading, denied, load failed, no lines, incomplete (save disabled), saving, ambiguous write (writes blocked), read only after posting.

Not included: payment on receipt, per-line discount and tax editing, barcode entry.
