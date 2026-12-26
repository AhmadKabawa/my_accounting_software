# A8 — Balance adjustments (CRUD index, detail, transaction dialog)

Routes `/finance/balance-adjustments`, `/:id`; add/edit as modal over list or A7. Source: `balance_adjustments`, parties/currencies/reasons (`ADJUSTMENT` only), scoped ledger balance. RLS: accounting.view/parties.view/balance.adjust/finance.view read, balance.adjust write; no branch column. Only RPCs `post_balance_adjustment` and `reverse_balance_adjustment` change status. Reverse links original and reversal. Prompt 2026-12-26 overrides old A8 accounting.post reference.

| Capability | Yes/No | Reason (one line) |
|---|---|---|
| Header count | Yes | Server exact count in query scope. |
| Statistics/KPIs | Yes | Four ListQueryStats server counts (all/draft/posted/reversed), status filters. |
| Search | Yes | Adjustment number and readable party name, before paging. |
| Filters / clear chips | Yes | Party, currency, side, status and inclusive date range; clearable. |
| Sort | Yes | Date, number, currency-grouped amount, status; stable id tie-break. |
| Paging / page-size | Yes | Server query via PagedListCubit. |
| Table | Yes | Number, party, currency, side, amount, reason, status, date. |
| Cards | Yes | Same identity and readable fields on phone. |
| Grid | No | No visual asset records. |
| View switching | No | One dataset. |
| Central field visibility | No | No approved policy. |
| Mode persistence | Yes | CrudListScreen table/card. |
| Selection | No | No batch safe mutation. |
| Bulk actions | No | Individual financial operations. |
| Add / quick create | Yes | Transaction dialog from list or explicit party/currency statement context. |
| Edit | Yes | Only draft and using shared transaction dialog. |
| Duplicate | No | Potential repeat financial entry. |
| Delete | No | Not requested; no deletion of durable adjustments. |
| Archive / activate / deactivate | No | No such lifecycle. |
| Per-row actions | Yes | Draft edit and detail. |
| Export | No | Out of scope. |
| Printing | No | Out of scope. |
| Empty without filters | Yes | Engine empty state. |
| No results | Yes | Engine no-results/reset. |
| Loading | Yes | Engine and editor busy. |
| Error / retry / stale | Yes | Engine and detail retry; preserve draft ID on RPC failure. |
| Refresh | Yes | After mutation and detail return. |
| Branch/role access | Yes | Global table RLS; no invented branch filter. |
| Currency/units | Yes | Money, AppMoneyDisplayBatch, no live conversion of posted amounts. |
| Open detail | Yes | Stable id and reverse links. |
| Detail identity / status | Yes | AppDetailHeader number/status/amount and permitted actions. |
| Detail sections / tabs | Yes | AppDetailFields in DetailPageTemplate; no tabs (short record). |
| Related records / usage | Yes | Original/reverse link through scoped lookup. |
| Breadcrumb / back | Yes | Finance list parent. |
| Confirmation + dirty | Yes | EntityEditor submit guard, confirm post/reverse; mandatory reverse reason. |
| Entity selection | Yes | Party and currency, active adjustment reasons; authorized balance only. |
| Responsive phone/tablet/desktop | Yes | Modal and list tested at 360/600/900/1200. |
| RTL/LTR, language | Yes | Registered bilingual AppKey. |
| Theme/density/accessibility | Yes | Core controls/tokens. |
| Report period/totals/drill-down | No | Counts only, no cross-currency totals. |
| Wizard progress/resume | No | Single transaction. |

Dialog: explicit party/currency context when valid; today, last valid or sole reason, no amount or side preset. FormSection/FormFieldRow, footer before → delta → after calculated in domain from visible balance; unavailable is not zero. Save draft and Post; create once, retain id on post failure, no double submit; never write status directly except default DRAFT insert (omit status entirely). Details: posted original may reverse only with reason and balance.adjust. Test permission, retry/same id, no direct status, scope/date/search/sort/counts, RTL/LTR and listed sizes. No Core edits/exceptions. Reviewer: project owner, based on supplied explicit prompt.
