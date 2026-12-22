# Purchase invoice detail access — Screen Design Brief

Route `/purchasing/invoices/:id`; composite document, existing read view and CRUD index remain unchanged. Actual contract: invoice header + supplier/currency relations, item rows, authoritative totals. Access: six RLS read permissions (any), branch view; no mutations from this screen. Reviewer: repository owner via draft PR. Reference: composite document recipe and existing PurchaseInvoiceReadView.

| Capability | Yes/No | Reason |
|---|---|---|
| Header count | No | Single document. |
| Statistics/KPIs | No | Existing authoritative invoice totals only. |
| Search | No | One ID in route. |
| Filters / clear chips | No | Document identity fixes scope. |
| Sort | No | Preserve line order. |
| Paging / page-size | No | Read one document. |
| Table | Yes | Existing line renderer. |
| Cards | Yes | Existing header and totals. |
| Grid | No | Financial rows. |
| View switching | No | One responsive read view. |
| Central field visibility | No | Existing permission-aware read view. |
| Mode persistence | No | No view switching. |
| Selection | No | No mutation. |
| Bulk actions | No | No mutation. |
| Add / quick create | No | Read-only route. |
| Edit | No | Read-only route. |
| Duplicate | No | Transaction document. |
| Delete | No | Read-only route. |
| Archive / activate / deactivate | No | Not record lifecycle editor. |
| Per-row actions | No | Existing lines read-only. |
| Export | No | Not requested. |
| Printing | No | Not requested. |
| Empty without filters | Yes | Not found or not visible under RLS. |
| No results | No | No search. |
| Loading | Yes | AppLoadingIndicator. |
| Error / retry / stale | Yes | Separate InlineBanner messages; retry header. |
| Refresh | Yes | Existing retry action. |
| Branch/role access | Yes | AccessSnapshot and RLS. |
| Currency/units | Yes | Existing Money/AmountFormatter. |
| Open detail | No | Already document detail. |
| Detail identity / status | Yes | Existing document number and status. |
| Detail sections / tabs | Yes | Existing document header, lines and totals, not tabs. |
| Related records / usage | Yes | Existing invoice items. |
| Breadcrumb / back | Yes | Existing AppBreadcrumb. |
| Confirmation + dirty | No | No editing. |
| Entity selection | No | No editing. |
| Responsive phone/tablet/desktop | Yes | AppPageBody and responsive read view. |
| RTL/LTR, language | Yes | AppKey localized banners. |
| Theme/density/accessibility | Yes | Core semantic banner colors and wrapping. |
| Report period/totals/drill-down | No | Single transaction, not report. |
| Wizard progress/resume | No | Not a wizard. |

Visual order: breadcrumb/title and retry; token gap; full-width single banner or existing identity, lines, totals. At 360/600/900/1200 the existing AppPageBody provides padding/scrolling, the banner wraps and does not clip. Read-only success unchanged. Initial/loading uses indicator; permission, known branch denial, absent/hidden invoice and load failure distinct; generic failure keeps retry available. Partial failure of optional supplier relation retains supplier ID. No new editor, allocation, print, attachments, or related navigation. No new exception to CRUD engine: individual composite document existing route.

RLS hides missing and inaccessible rows alike: do not infer existence or branch from an empty response. Report not found/not visible; show branch denial only when authoritatively known (e.g. returned invoice branch fails current snapshot, or no viewable branches).
