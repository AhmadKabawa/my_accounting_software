# Integration impact — purchase invoices
1. Suppliers/parties, branch and warehouse access, catalog variants/barcodes, currencies and rates, payments and inventory.
2. Select active records; create supplier through A route preserving draft; no inline complex create.
3. Supplier, payment, stock movements, return links only through routes; ones absent on vscode remain pending.
4. AppScanInput, VariantMatrixEntry, StatusStepper, StickySummaryBar, Money, paged list and get_my_access.
5. purchasing.view/create/post and branch operation; warehouse scope, costs.view before reading valuation and finance.payments for pay-on-receipt; deny on failed access.
6. Positive quantity/cost, currency matching, supplier number unique per supplier, due date >= invoice date, safe receipt warehouses; B-73 confirms net subtotal after line discounts and header-only discount; enable line discount after correcting/tests of Flutter calculator and payload.
7. Server filters/sort/page, no aggregate from partial page.
8. DRAFT only CRUD; posted only return; payment after posting must not retry invoice; deletion compensation only DRAFT.
9. B-70 open; B-71 applied/SQL simulated and B-73 documented/comment migration + regression SQL simulated; no Flutter migrations. No atomic invoice+payment. Check persisted totals, and surface partial edits.
10. Fake APIs, domain, cubit, responsive matrix; owner JWT/RLS, ERP16, closed period, weighted average and balanced journals remain NOT_VERIFIED.
