# INV-02 — transfer draft

Routes: /inventory/transfers/new?from=&variant= and editable DRAFT /inventory/transfers/:id. Composite document.
- Source: operable warehouse; destination: distinct, visible warehouse (central permission). Notes optional.
- Lines: variant unique; decimal requested > 0, four decimal places; availability read from v_stock_available; unknown is not zero.
- Core: FormPageTemplate/FormActionBar, AppScanInput, CoreEntityPickerField, VariantMatrixEntry, StickySummaryBar, UnsavedChangesGuard.
- Desktop: header -> source/destination/notes -> scan and product matrix -> grouped lines -> summary/actions; phone: same order, stacked controls/cards.
- One form scroll, fixed save action, no generic edit of posted documents. Confirm sender change; retain lines and reload availability.
- Save via save_stock_transfer_draft only; version and UUID supplied in header; missing RPC fails closed; preserve entry. No edit of costs/status. Exceeding known availability blocks approval, not draft save. Unknown availability blocks approval.
- Yes: scan, product search, color/size entry, quantity and count summary, dirty guard, validation, busy/retry and access checks.
- No: price/financial totals, print, attachments, allocation, bulk duplicate (unsupported/not relevant).
- Test narrow and wide, both locales/themes; no live REST/JWT/RLS verification.
