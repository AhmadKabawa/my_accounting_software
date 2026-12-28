# O3 — Screen Design Brief: تفاصيل المالك / Owner detail

Status: proposed, pre-Dart. /parties/owners/:id; entity detail plus independently scoped flat history.
Sources: [detail recipe](../ui/recipes/detail.md), [detail card](../ui/templates/entity_detail.md), [read-only recipe](../ui/recipes/read_only_list.md), [schema](../backend/DATA_MODEL.md#owners), S36/S72.
Stable pageKey by route and owner.id; breadcrumb returns O1, no business effects on read.

## Data contract / permissions
- owners.id lookup plus embedded parties(id,name,phone,email,address,party_type); owner read owner.transactions OR accounting.view; party attributes require parties.view. A hidden embed is unavailable, no guess; not found vs denied vs retryable failure distinguished where server exposes distinction.
- Header identity, active label, nullable percentage; edit owner.transactions; withdraw/contribute only active owner AND finance.payments AND owner.transactions AND operable selected eligible branch. O4 launcher uses exact owner.id and party_id, revalidates active; no action if branch or permission unavailable.
- History: payments filtered by exact party_id, payment_type in OWNER_WITHDRAWAL/OWNER_CONTRIBUTION and authorized branch, includes payment_date, id, type, status, reason_id/name, lines financial account/currency/amount/direction. Preserve multiple lines per payment and currency independently. Do not select allocations or derive owner balance; no amount/card total unless backend supplies per-currency aggregates.
- Independent read scope is payments RLS (finance.view/finance.payments/payment.cancel/accounting.view/sales.view/purchasing.view/reports.view + viewable branch). Don't expose unauthorized history. Stable id/date sorting; secondary sort type then date/id; server-paged, history search reference number or ID (contract verify), status/type date filters only if supported. Read-only, no add/edit/delete/bulk/duplicates/export.
- History row can link to existing payment detail only when owner types safe in mapper and target read route permits it; retain current voucher routes/statement links. Reverse only validated state, nonreversal POSTED and payment.cancel + branch, through existing server RPC, not direct update.
- Read-only flat history requires shared list engine. Need verify embedded engine via DetailPageTemplate sideSections; no standalone nested scaffold or AppDataView-only bypass. If missing, use a separately navigable engine-backed history section via approved route/decision rather than custom engine; verify Core fit before Dart. No second stats group, no aggregates from page.

## Composition
Desktop: [breadcrumb] [identity/status/% + actions] → [party fields] | [history scoped list, search/sort/paging].
Phone: [breadcrumb] → [identity/status/% + actions wrap] → [party fields stacked] → [history cards/paging].
Core: DetailPageTemplate, AppDetailHeader, AppPageSection, AppDetailFields, engine for history, AppBatchedMoneyText.resolved (native and saved snapshot only), AppRowActions when link permitted. Tabs/attachments/inline edit/print/export no; use O2/O4 shared launchers. No exceptions approved.
Independent history loading/errors don't erase owner header; if scope lost remove stale history immediately; no owner balance, no synthetic currency equivalent.
Tests: permission matrices, missing and RLS-masked party/lines, paging scoped filters, route links, stale responses, reverse guard, 360/600/900/1200 RTL/LTR themes and all loading/empty/no-results/denied/error/readOnly/busy/dirty incl long names. Not run.
