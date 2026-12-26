# A7 — Party statement (report, embedded read-only ledger)

Route `/finance/statements/:partyId`; A7 owner brief dated 2026-12-26. Source: `party_ledger_entries` under A-76 RLS, source documents under their own RLS, `v_open_documents`, `list_party_advances`. Read: `parties.view|accounting.view|finance.view|reports.view`; operation permissions separately checked. Party role/phone may be absent under their own RLS. Positive debit-minus-credit means owed to us; negative means owed to the party. Currency tabs never mix currencies; the scope is visible branches, including authorized general entries. A-76 restricted REST/JWT verification remains pending (retain existing fail-closed balance access policy until verified).

| Capability | Yes/No | Reason (one line) |
|---|---|---|
| Header count | No | The report answers balances, not record counts. |
| Statistics/KPIs | Yes | Domain opening, debit, credit, closing and visible advances from complete scoped reads. |
| Search | Yes | Source document number on the full currency history within the period. |
| Filters / clear chips | Yes | AppDateRangeField (this month), entry type and clear search; summaries retain period scope. |
| Sort | Yes | Date/id and amount; running balance visible only in chronological ascending unfiltered view. |
| Paging / page-size | Yes | Complete keyset backend pages before calculation, then ledger display pages. |
| Table | Yes | Ledger columns date/type/document/debit/credit/running. |
| Cards | Yes | Readable alternative for narrow screens. |
| Grid | No | Financial rows, not visual previews. |
| View switching | Yes | AppTabs for each currency with activity. |
| Central field visibility | No | No approved field policy. |
| Mode persistence | No | Currency is report context, not stored mode. |
| Selection | No | Ledger history immutable. |
| Bulk actions | No | No mutation of ledger history. |
| Add / quick create | No | Source transactions through owning routes only. |
| Edit | No | Ledger append-only. |
| Duplicate | No | Financial history cannot be duplicated. |
| Delete | No | Ledger append-only. |
| Archive / activate / deactivate | No | No state transition. |
| Per-row actions | Yes | Navigate to authorized source detail if available. |
| Export | No | Out of scope; log gap. |
| Printing | No | Out of scope. |
| Empty without filters | Yes | No visible currencies/entries, not invented balance. |
| No results | Yes | Type/search empty; clear filter. |
| Loading | Yes | Distinct scope and data load states. |
| Error / retry / stale | Yes | Failed page prevents incomplete balance. |
| Refresh | Yes | After source transaction/advance/adjustment. |
| Branch/role access | Yes | RLS, AccessSnapshot; no company-wide claim. |
| Currency/units | Yes | AppMoneyDisplayBatch with resolved native posted amounts. |
| Open detail | Yes | Source route only, stable ID. |
| Detail identity / status | Yes | Party name, actual roles, phone. |
| Detail sections / tabs | Yes | One currency per tab. |
| Related records / usage | Yes | Open docs and visible advances, not ledger inputs. |
| Breadcrumb / back | Yes | Finance balances parent. |
| Confirmation + dirty | Yes | EntityEditor operation dialog for advance; confirmation for posting. |
| Entity selection | Yes | Select authorized open invoices of one type and branch. |
| Responsive phone/tablet/desktop | Yes | 360/600/900/1200, phone readable cards. |
| RTL/LTR, language | Yes | AppKey and directional layout. |
| Theme/density/accessibility | Yes | Core controls and tokens. |
| Report period/totals/drill-down | Yes | Report composition, Money calculations in domain, not Widget. |
| Wizard progress/resume | No | Single scoped operation. |

Advance dialog: `showTransactionDialog`/EntityEditor, eligible open documents, positive four-place Money allocation, fixed summary (visible advances before; remaining invoice balances after; refresh the ledger for the actual visible advance balance), due date and current remainder per selected invoice, busy/dirty guard locked before confirmation, `finance.payments` + branch operate. Visible advances differ from backend consumption across branches; ERP22 details must be represented as currency amounts; no cash movement. No direct payment feature imports. The pending RPC is invoker-only and not deployed; client reads the ledger through all keyset pages. No Core edits or exceptions requested. Test multipage date/id ordering, currency separation, filter visibility, permissions, atomic apply RPC payload and ERP22 amounts, RTL/LTR and listed widths. Reviewer: project owner, based on supplied explicit prompt.
