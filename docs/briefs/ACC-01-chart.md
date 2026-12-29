# ACC-01 — Chart of accounts

Route `/accounting/chart`; hierarchy (owner-approved CRUD exception), account editor transaction dialog.

Goal: inspect the chart and safely maintain posting accounts. Mapping tab is a sibling route.

Desktop: breadcrumb / header + Add | tabs | four summary cards | search, type/status, sort, expand/collapse | tree rows with account properties and actions.
Phone: same order; each account is a wrapped card, capped directional indentation and parent path; editor is a safe-area transaction sheet.

| Capability | Decision and contract |
|---|---|
| Header / breadcrumb / route tabs | Yes: AppPageBody, AppPageHeader, AppBreadcrumb, AppTabs controlled by route. |
| Summary | Yes: total, active, postable, missing global keys; no child balance totals. |
| Search / filters / sort | Yes: code/name, type/status, sibling code/name; query parameters; flat results with parent path. |
| Hierarchy | Yes: full authorized account snapshot, stable sorting, orphans visible, cycle-safe traversal; only expanded nodes rendered. |
| Add/edit/status | Yes: accounting.manage only; no delete or duplicate; system fields locked. |
| Editor | showTransactionDialog + EntityEditor; parent picker (active aggregate, no self/descendants), required code/name, inherited type, default normal balance. |
| Balances | v_account_balances, Decimal; base currency metadata from currencies; missing/aggregate shown as unavailable. |
| Other consumers | Accounts are reference entities; use typed same-feature picker source in ACC-01; existing finance references unchanged. |
| Drag/drop/import/export/bulk | No: no requested contract. |

Read: accounting.view/manage or finance.view/manage. Account id bigint; parent nullable bigint; code <=30 unique, name <=200, type and balance enums; booleans postable/system/active; system flag server-owned. No audit fields editable.

RLS may hide movement. Absence of visible movement is not proof of global absence; backend guard request. No client-side move into a cycle, no postable parent, no postable account with children.

State: initial/loading, authorized empty, filtered empty, failed/retry, forbidden; balance/currency read failures have one scoped retry in the ready chart, retaining hierarchy, expansion, filters and unavailable values while pending. Account/mapping failures still require full reload; fresh write validation is unchanged. Busy and dirty are owned by the shared editor. Single page scroll. Confirm status mutation. Keep user input on failed save.

Verification: CI only (Flutter 3.38.1); tree and parent/deactivation rules, repository contract, Cubit concurrency, routes/permissions, 360/600/900/1200 direction/theme. REST/JWT/RLS and real devices not tested.
