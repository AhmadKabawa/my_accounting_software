# Sales history and returns (POS-08 / POS-06)

Status: proposed, 2026-12-27. Windows is the primary workflow. Web and narrow panes follow the same routes. The two tabs support finding a posted document and following its linked records. The return is one document, with a confirmation before posting and a receipt afterward.

Sources: [S19 and S80](../../product/scenarios/05_sales_pos.md), [navigation](../../product/ERP_Screen_Navigation_Map.md), [data model](../../backend/DATA_MODEL.md), [screen standard](../../ui/screen_standard.md). The single-page return and Core printing follow the task decisions. The POS checkout branch matches main at `562e407`. The two flows use their own feature and print projection.

## Screen Design Briefs

| Route | Type and permission | Scope and action |
|---|---|---|
| `/sales` | Read-only list, `sales.view` | Posted invoices and posted returns in accessible branches. Open or print either document and start a return on an eligible invoice with `sales.return`. |
| `/sales/:id` | Entity detail, `sales.view` | Posted identity, branch, cashier, shift, dates, native total, line SKU/color/size and quantities, unit price, discount, net, payments and past returns. Return action stays visible with a localized reason when unavailable. |
| `/sales/:id/return` | Composite document, `sales.return` with operating branch scope | Posted invoice, remaining quantities, barcode, explicit condition, required reason, restock, cash or customer credit and confirmation. A successful response exposes the return number, receipt and invoice link. |
| `/sales/returns/:id` | Read-only detail, `sales.view` | Posted return, original invoice link, condition, reason, quantity, restock, method and cash payment, when present. Reprint from the posted record. |

### History

| Capability | Decision and implementation |
|---|---|
| Header, tabs, responsive results | Yes. Sales menu entry, invoices and returns tabs, `CrudListScreen` with a read-only `CrudListConfig`. Preserve row identity across table and cards. |
| Search, dates, filters | Yes. Search document/invoice number and customer name. Inclusive date range via `AppDateRangeField`, branch/customer/cashier/shift via `CoreEntityPickerField`, invoice payment status. Display valid filters per tab and restart paging on changes. |
| Ordering and paging | Yes. Newest first by default, alternative by numeric gross total, tie-break by ID in the same query. Server pages. Alternative amount sort orders nominal amounts and displays each native currency. |
| Summaries | Two server counts per tab within the current filter and branch scope. Invoices: all and with posted returns. Returns: cash and credit. Counts have loading/unavailable states. |
| Columns and phone cards | Number, date/time, customer, cashier, native total, payment and returns badges for invoices. Returns show method. Phone groups number with amount, customer with time, then badges and actions. |
| Actions | Open, reprint, and eligible invoice return. Create/edit/delete/duplicate/bulk/selection not applicable to posted history. No alternate table controls besides Core view adaptation. |

### Invoice detail

| Capability | Decision and implementation |
|---|---|
| Header, breadcrumb and sections | Yes. `DetailPageTemplate`, `AppDetailHeader`, `AppPageSection` and `AppDetailFields` keep identity, payment state and amount above the lines, payments, previous returns and metadata. |
| Posted invoice actions | Reprint marked Copy. PDF sharing through the supported print surface. Return with denial/ineligibility reason. Posted values and currency come from the snapshot. |
| Linked records | Yes. Open a posted return or go back to Sales. Tabs, editor, attachments and activity timeline add no supported record here. Costs and profits stay outside the display projection. |

### New return

| Capability | Decision and implementation |
|---|---|
| Context and lines | Invoice header, Core `AppScanInput`, cards with remaining quantity, selection and bounded counter, condition, reason and restock. Return all fills remaining quantities and keeps reasons explicit. A matched scan adds one when capacity permits. |
| Layout | Desktop uses a scrollable lines pane and fixed side summary. Phone uses the same line order with fixed bottom summary. The side-by-side option preserves visible method and total when there is room. A single-column scroll with an inline total would send the desktop cashier between the selected line and the submit action. |
| Summary and confirmation | Piece count, refund amount, cash limit, large method choices and Post. Confirmation shows amount, method and finality. Confirmation is a short prompt without duplicate form inputs. |
| Input and exit | Tab follows document order. Escape/back use the dirty-exit guard. While a request is unresolved its payload and UUID remain together. Retry reuses the same UUID. Successful completion replaces editing with return number and print/navigation actions. |
| Lifecycle | One atomic submit. Client quantities and selections are editable. Pricing, caps, accounting and stock routing are server decisions. Wizard, standalone save, approval and cancellation are outside the flow. |

### Return detail

| Capability | Decision and implementation |
|---|---|
| Header and sections | `DetailPageTemplate` with posted identity, refund method, native amount, lines and linked payment. Breadcrumb links to Sales and the invoice link uses the record identity. |
| Actions | Reprint marked Copy. No editor, duplicate, delete, timeline or separate tab. Use the same receipt snapshot for the initial print and subsequent copies. |

## State and verification

All reads distinguish loading skeleton, missing/no results, denial, and retryable error. A fully returned invoice presents a dedicated state. The return keeps inputs on validation or request errors, maps ERP02/10/18/22 to localized messages, and disables posting while busy. Branch access is authoritative on the server. Use Core tokens, directional layout, localized AppKeys, Latin numerals and tabular digits for amounts. Verify at 360, 600, 900 and 1200 logical pixels, in RTL/LTR, with long values and keyboard navigation. Print uses saved data and changes neither stock nor balances.

| Acceptance | Planned evidence |
|---|---|
| S19-AC1 / AC3 | Rollback suite verifies sellable and damaged stock moves independently, including missing damaged warehouse. |
| S19-AC2 | Rollback suite verifies posted refund and allocation and rejects invalid cash before return posting. |
| S80-AC1 | Read query and widget checks cover matching a posted invoice by number. |
| S80-AC2 | Receipt snapshot test compares the initial and copy content and checks for zero writes during printing. |
| S80-AC3 | Detail action widget check covers a posted invoice and absence of an invoice cancellation action. |

## Backend contract

Reads use caller-scoped data and stable paged queries. Project only display fields. Quantities and amounts are decimal strings in the new RPCs. `get_sale_return_context(p_sale_id bigint)` returns invoice identity, currency with precision, exchange rate, default eligible warehouse and optional open session, customer, sold/returned/remaining quantity and calculated refund price per line, barcodes, paid amount, cash limit and stable blocking-reason codes.

`create_and_post_sales_return(p_request jsonb)` accepts `request_id` (UUID), `sale_id`, `warehouse_id`, `refund_method`, optional `session_id` and `items[{sale_item_id, quantity, condition, reason, restock}]`. Row-lock the invoice, check the exact replay of the caller's payload, and validate remaining posted quantities and monetary caps. Cash uses a shift-owned cash account in the invoice currency and original rate, and posts a `REFUND` and allocation before the existing return operation. Credit requires a customer. The response exposes return ID, return number, total and optional payment ID. The caller never sends a price.

The live project calculates due as original invoice minus posted returns and paid as allocations minus posted cash refunds. A credit reduces due; cash also reduces paid. The live posting path creates signed movements for payment lines. Live reconciliation uses the supplied expected value; the pending v57 expected-cash function subtracts all `OUT` movements. Closing coverage therefore depends on v57, which is not yet installed on the test project.

## Accounting decisions

The owner approved reversal of original line tax according to returned
quantity. A partial return uses the original line tax, independently of the
invoice discount and cash refunded. Apply currency rounding cumulatively,
subtract posted refunds, and use the exact saved invoice total when the last
quantities are returned. The server provides the previous refunded amount and
each line's total return value so the client preview follows the same rule.

A positive cash refund requires a posted cash payment before the return.
Zero-value cash selections still require the cashier's open shift and produce
no payment line. See [migration verification](../../backend/reference_migrations/59_sales_history_returns.md).

Windows printing and a physical scanner remain separate device checks.
