# Screen Design Brief · POS counter · 2026-12-28

Web-first redesign of /pos/sale in PosWorkspacePage, based on 0f3fce5. Extends the registered [cashier brief](../../briefs/pos-cashier.md) and [audit](../../audits/POS_UI_CORE_ARCHITECTURE_AUDIT_2026-12-28.md). One active shift, one current document. No new routes, exception or Core change. Cashier scans, checks the selected variant and total, confirms a server quote, then starts the next sale. Success requires POSTED.

## Journey and layout

| Area in reading order | Wide (PosLayout) | Phone / narrow tablet |
|---|---|---|
| Shift | Till, employee, connection, held orders, sales, shift tools | Compact identity and grouped actions |
| Basket | Tabs, customer, pricing settings, lazy lines | Same, with catalog launcher |
| Catalog | AppScanInput, category rail, independent filters and sort, lazy AppProductCard grid | F2 / search opens scoped sheet |
| Settlement | Pinned estimate, discount, hold, pay | Pinned controls with wrapping and short labels |
| Payment | Exact native tender with account and server total, or existing advanced editor | Scroll content above confirmation |

Alternative catalog-first layout with a hidden cart would impose a second navigation step to correct a scan. Keep the cart visible and use the existing split threshold, mirroring start/end. PosSale owns focus and dialogs, PosController serializes transitions, PosLayout owns panes and independent scrolling. No extra dashboard, KPI cards, bulk, duplication, allocation table, export, attachments or generic edit of posted data. This is a composite document, including the specialized multi-tender confirmation. Inline line/invoice adjustments edit the draft. The existing blind-count wizard, collection transaction dialog and read-only indexes retain their own lifecycle.

## Priorities, capabilities and contract

| Priority and evidence | Decision | Scope and acceptance |
|---|---|---|
| P1 POS-01/04 controller, tabs | Stage session, allowed lists, stored tabs, policy and customer before switch. Serialize tab changes and isolate in-flight work. | Cashier + branch + session, basket UUID, optimistic updated_at. Reject late access changes. Failure keeps prior context. |
| P1 POS-10 checkout | Persist frozen request before send. Pending dominates transient errors. | sales.create, sales.post, finance.payments, pos.session. No offline checkout. Retry via status and same UUID. Exact tender requires a unique eligible account in invoice currency, zero remainder and explicit confirmation. No guessed FX, tax or final amount. |
| P1 POS-03 close | Retry initial read in place. | Preserve explicit recorded count before expected amounts and reason on recount. No change to reconcile.cash or pos.manage. |
| P1 POS-02/06/07 catalog | PosRepository.catalogProducts / catalogCategories. Server name, SKU or barcode, category ID, available and NAME or BEST_SELLING with name/ID tie break. | Terminal, list, currency. Keep all availability by default for price lookup. User-local starred IDs, advance authorized pages automatically while searching for matches, stop at contract bound and disclose partial state. No totals inferred. Retain stale grid inert on refresh, retry failures, clear filters on empty. |
| P2 PosCart and PosSale | Unit price, variant, explicit line discount, net estimate, one shared adjustment editor, visible shortcuts. | sales.discount, existing cap and exceptional permission. Decimal input, Money and existing formatter/batch, server validates. Delete with undo. Price change requires review. Restore focus, no cart shortcuts in text. |

Sources are PosRepository, PosBasket, PosPaymentPreview and migrations 57–59 in docs/backend/pending_migrations. Saved draft and receipt carry discount, items with unit_price, quantity, discount and total_price, currency_id, tax, rounding_amount and total_amount. Print saved draft only with explicit non-invoice legend and no barcode. Posted snapshot retains invoice number. Printer failure never submits. Resume a held draft in its own tab when the current one has work, with price warning and UUID protection. No duplicate active drafts.

Existing customer picker and quick create, collection, return via sales, history and expense gates retain branch checks. Expense deployment depends on migration 74. No live SQL, deployment or RLS claim. Proposed backend work for review (BACKEND_REQUESTS exceeds the document size limit):
- Filter authorized product IDs before paging, with multi-category union and independently defined effective offers, same visibility, price and order. A table alone cannot establish promotion eligibility.
- Add scoped held labels and cheap counts. Specify privacy and conflict handling across devices.
- Define cash movement permissions/reconciliation and atomic exchange before adding financial actions. No simulated movements or exchange.

## Validation

Flutter guidance on lazy lists, constraints, large fonts, debouncing, non-hover actions and inline errors informs the design. Keep Core tokens, AppButton and AppIconButton, directional layout, localized AppKey labels and keyboard equivalents. No hover-only control or new theme. Verify ar/en, light/dark, narrow through desktop, scaled long labels, initial loading, filtered empty, stale search, retry, denied, offline, busy and pending. Test rapid scans, 100 lines, late favorites, held conflicts, split and exact payment, count failure, discount printing. Manual device checks cover HID, thermal rolls, Windows and phones. Server concurrency, JWT and migrations require separate environment evidence.

Arabic widget captures with fixture products and discount permission show the [desktop sale](../reviews/pos-counter/sale-1366-light.png), [phone sale](../reviews/pos-counter/sale-390-dark.png) and [phone catalog](../reviews/pos-counter/catalog-390-light.png). Regenerate with CI=true and test/features/pos/pos_final_visual_evidence_test.dart. Test data and elapsed time are illustrative.
