# ACC-02 — journal index
Route /accounting/journal; read-only list, no exception. Primary task: find and inspect generated entries.
Contract: journal_entries (id, entry_number, entry_date, description, fiscal_period_id, branch_id, source_type, status); joined visible names, no inner joins hiding a row. RLS read accounting.view/manage/post, branch scope. No add/edit/delete/duplicate/bulk.
Desktop: breadcrumb / header → four exact count cards → search, sort, date range, period, branch, source, status → table → page.
Phone: same order, filters wrap/collapse via engine, cards instead of dense table; one page scroll. Widths and spacing Core tokens.
| Capability | Decision |
|---|---|
| Header / stats | CrudListScreen/CrudListConfig, ListQueryStats; all/posted/reversed/draft counts ignore selected status, honor other filters |
| Search/order | server search reference/description; stable date or number + id; query URL |
| Filters | AppDateRangeField; period and branch picker; global branch; translated source/status; unknown reference unavailable |
| Data | CrudDataSection, row tap to detail, table/cards; no monetary page aggregate |
| Actions | read only; no export or mutation requested |
| States | access denied, loading, error/retry, empty vs filtered empty; exact-count failures show unavailable |
Checks: fakes; 360/600/900/1200 × direction/theme; deep link, count and stable queries. REST/JWT/RLS not verified; no local runtime.
