# T1 — Screen Design Brief: قائمة التحويلات المالية / Transfers

Status: proposed, pre-Dart. /finance/transfers. Read-only index with capability-gated create; mutations are not performed on rows. [Read-only recipe](../ui/recipes/read_only_list.md), [card](../ui/templates/read_only_list.md), [schema](../backend/DATA_MODEL.md#money_transfers), S33.
Stable screenId money-transfers, route pageKey, rowId=money_transfers.id; details /finance/transfers/:id. No POS history rewrite.

## Data
money_transfers id, from_account_id, to_account_id, from_amount, to_amount, exchange_rate nullable, transfer_date, status, related_party_id nullable, notes, reversal_of_id nullable; named FK account joins with currency id/code. One account may be hidden (RLS read OR), keep record and show unavailable for name/currency when unknown, never infer from other side. Read finance.view OR finance.manage OR accounting.view and RLS authorized account branches; no synthetic branch_id on transfer. Accounts with null branches follow exact RLS.
Paged search ID exact numeric (avoid unsupported ilike on bigint) or notes ILIKE, typed status, from/to account filters server IDs, inclusive date range AppDateRangeField with ERP local-date to UTC bounds, sort date/amount then id. Account selection remote typed source; keep inactive historical account filter if visible. Counts exact all/draft/posted/reversed on same authorized non-status filters; click applies/clears status; CANCELLED can appear in all or explicit filter, no misleading total sum. No FX aggregate.
Create requires finance.manage and eligible accounts (T2); route read independent. All rows read-only including POS-origin; use detail tap; no edit/delete/duplicate/status/bulk row actions or export/print.

## Layout & capabilities
Desktop [Header/breadcrumb + New transfer] → [four server count cards] → [search | status | from | to | dates | sort | view] → [date | from | to | sent | received | status] → [count/pages].
Phone: cards wrap, compact filters & search x, data cards with two money/currency groups, no horizontal overflow. Table/cards yes, grid no; count/search/sort/stats/manual refresh/clear filters yes; add gate yes (explicit exception to read-only recipe's default false without mutation on list); row actions off, link to detail yes.
Core: CrudListScreen/CrudListConfig/CrudDataSection, PagedQuery/PagedListCubit, ListQueryStats, ListStatsBar.standard, AppDateRangeField, AppMoneyDisplayBatch/AppBatchedMoneyText.resolved, numeric cells. No independently constructed ListPageTemplate. Sidebar Finance > Operations and Finance hub; no parties roles copied.
States loading/refresh/error retry/empty/no-results/denied/readonly, unavailable counts, hidden account, stale scope/query ignored; no zero placeholder. Tests: exact counts/card filters, search id/notes, date bounds, stable ordering/ties, RLS missing joins, status/capability permission and link; matrix 360/600/900/1200 RTL/LTR themes all states. Not run.
