# Purchase invoice reading — Screen Design Brief

## Routes and job

- `/purchasing/invoices` is a read-only index with the existing authorized shortcut to create a draft. The reviewer finds the right document and opens it from a table or card. Keep `CrudListScreen`, `CrudListConfig`, `CrudDataSection` and the existing paged cubit.
- `/purchasing/invoices/:id` is a composite document. The reviewer identifies the invoice and its status, verifies the recorded totals, and inspects the individual variants and their destinations. Keep `AppPageBody`, `AppPageHeader`, breadcrumb, `AppCard`, `StickySummaryBar` and the shared product-line adapter.

## Invoice index

| Capability | Decision and reason | Contract and component |
|---|---|---|
| Search | Yes. Label the two searchable identifiers. Supplier names have a separate exact-entity filter. | `PurchaseInvoiceQueryParameters` applies a literal partial invoice number and exact positive system ID before pagination. |
| Filters | Yes. Supplier, branch, document/payment status and invoice date range are the useful supported dimensions. | Supplier lookup, branch options from the viewable access snapshot, status values, and open-ended inclusive `AppDateRangeField`. Keep active chips and reset. |
| Ordering | Yes. Keep newest invoice date by default, with due date and invoice number. Retain the existing sort on native amount, labeled accordingly. | Server columns `invoice_date`, `due_date`, `invoice_number`, `total_amount`, with ID tie-break. An amount sort compares stored numbers and has no currency conversion. |
| Summary | Yes for status counts; no for a monetary summary. | Three clickable status counts from exact server pages in the current search/supplier/branch/date/payment scope, with loading and unavailable states via `ListQueryStats`. |
| Results | Yes for table and cards with shared identity and route. No additional data tabs. | Show invoice number and system ID, supplier, branch, invoice/due dates, document and payment badges, and labeled total with its currency. Use existing data display, numeric table alignment and saved equivalent behavior. |
| Operations | Only the existing permission-gated new-draft shortcut and opening a document. | Access snapshot plus server access rules. No row mutation, duplicate, bulk, export or field visibility policy. |
| States | Yes. Initial access/loading, permission denial, failure/retry, empty, filtered no matches, and stale-data state. | Existing access snapshot and list engine. Different hints for an empty list and a search with no matches. |

## Invoice document

| Capability | Decision and reason | Contract and component |
|---|---|---|
| Identity and status | Yes. Show the invoice and payment status next to existing header data, without repeated lifecycle indicators. | Supplier and branch labels already available to authorized readers, ID/number/dates/notes and currency from the read model. Keep the supplier link when allowed. |
| Lines | Yes. Group by product ID, disclose variants, and retain every warehouse line separately. Unmatched historic records remain visible. | `PurchaseInvoiceItem` provides variant label/SKU/ID, product label/ID and warehouse ID. Resolve a name from the current access snapshot or show the ID. Show protected unit/extended cost only under the existing cost rules. |
| Totals | Yes. Place a labeled document summary near identity. | Use stored subtotal after line discounts, document discount, tax and total with native currency, posted book snapshot when available, and the existing labeled draft base estimate. No new calculations or finance policy. |
| Lifecycle actions | Yes. Put the current status-eligible actions after identity/summary. | Draft: post, edit, copy and delete under the existing state and permission checks. Posted: permitted payment/retry, return, print and copy. Cancelled or uncertain: retain existing restrictions and reload flow. Scoped line editing stays in its own product group. |
| Other capabilities | Existing authorized posted returns section and links only. | No new attachment, allocation, export, event history, reverse, generic posted edit/delete or exception to the screen registry. |
| States | Yes. Keep scoped loading, denied, missing, failure/retry, empty lines and uncertain-write recovery. | Existing route/editor/access guards. Never treat a scope failure as an empty invoice. |

## Layout and acceptance

- Compact index: header → status counts → engine controls → cards/table → paging. Wide index: same reading order with room for invoice and due date columns.
- Compact document: header/breadcrumb → identity/status → totals → available actions → product groups and disclosures → related returns. The same flow widens its wraps on desktop. Statuses carry localized text as well as color. Document and card labels precede their values.
- Reuse the current app theme, spacing and directionality, and the Core list viewport behavior. Verify 360/600/900/1200 logical px in Arabic/English and light/dark. Cover result identity, filter and sort requests, no matches, blocked reads, multiple warehouse lines for a SKU and preserved status-specific actions. GitHub Actions provides the Flutter evidence.

## Backend limits

- The current read contract has no scoped financial aggregation by transaction currency, cross-currency normalized ordering, free-text supplier/product/warehouse search, currency filter, warehouse filter or guaranteed embedded warehouse display name. Counts come from the server; aggregating loaded pages or adding unsupported controls would misrepresent the data.
- Any future monetary list cards require a server query returning per-currency aggregates with the same authorization and search/filter scope. Supplier selection and access-scoped warehouse names meet the present workflow using the existing contracts.
