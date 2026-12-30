# Recipe — composite document (invoice / voucher)

[Classify](../screen_type_decision.md) · [Complete the Brief](../screen_capabilities.md) · [Editor contract](../editors.md) · [Layout](../layout_rules.md) · [Template card and pilot](../templates/composite_document.md)

## Required

- [ ] Keep the document index on CrudListScreen; classify the individual document route separately. Document the exception to the flat engine if the composite section cannot fit it.
- [ ] Compose AppPageBody/AppPageHeader, breadcrumb, AppCard groups, AppDataTable or feature line renderer and Core input/picker controls. Identify document number, branch, party, currency, date and status only when supported.
- [ ] For the registered POS cashier workspace, `PosLayout` is the specialized Core composite-document template in place of AppPageBody/AppPageHeader. The header, scrollable basket/catalog, and fixed settlement summary must still satisfy this recipe. Set `catalogFirst` to lead with products and `compactMode` from the usable pane when the shell shares space with checkout. Purchase capture uses that same workspace through the guarded `FormPageTemplate.layoutBuilder` and `PosLayout.settlementDetails`. Keep settlement controls in the single main scroll when the usable pane is narrow.
- [ ] Separate header, lines, quantities/prices, summaries/totals (when applicable) and permitted actions. Use Money with AppMoneyDisplayBatch and AppBatchedMoneyText. Keep posted records out of live batches and use AppBatchedMoneyText.resolved with the saved snapshot. Use server totals grouped by currency; don't calculate posting in widgets.
- [ ] Specify lifecycle transitions and action-level permission with backend (draft/save/post/reverse/cancel only if supported). Enforce immutable posted records and safe transaction semantics.
- [ ] Handle loading/denied/not found/error and dirty/validation/busy/retry. Prevent duplicate submissions; confirm destructive transitions and keep user entry on failure.
- [ ] Verify line validation, rounding and scope, exact status behavior, phone and desktop layouts.

Use `ScreenEngine.documentSplitBreakpoint` for a document editor with a source reference beside the form. On narrower viewports keep both regions in the document scroll, with the reference collapsible.

## Optional

- Allocations: use AllocationTable (UI contract, not accounting algorithm) when assigning payments or amounts; BalanceStrip, StickySummaryBar or StatusStepper only after checking their actual props/consumer fit.
- Print through existing document service if supported, export or related document drill-down with permission, attachments, stock/warehouse link, preview.

## Prohibited

- Generic delete/duplicate/post on a funded or posted document, misleading editable history, fictitious backend action. No giant custom editor framework; same sections, validation and shared fields as all forms.

## Evidence

[PurchaseInvoiceDetailsScreen](../../../lib/app/features/purchasing/invoices/presentation/pages/purchase_invoice_details_screen.dart) uses AppPageBody/AppPageHeader and a read view, with invoice-level access. [PurchaseInvoicesScreen](../../../lib/app/features/purchasing/invoices/presentation/pages/purchase_invoices_screen.dart) uses CrudListScreen. Do not infer a fully editable/postable invoice from a read-view example.
