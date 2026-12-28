# ACC-01 — Accounting mappings

Route `/accounting/mapping`; embedded hierarchy companion (owner-approved exception); mapping assignment transaction dialogs.

Desktop: shared breadcrumb/header/tabs → warning count → mapping key rows → selected key's global and branch overrides.
Phone: same flow with wrapped cards; one scrolling page and one scrolling editor with fixed actions.

| Capability | Decision and contract |
|---|---|
| Frame/tab | Yes: shared page frame, route-controlled AppTabs. |
| Missing filter | Yes: `?missing=1` from chart; clear via navigation. |
| Key rows | All 24 known keys; append unknown server keys, never suppress. Global mapping and count of visible overrides. |
| Editor | One assignment at a time; active postable account picker; optional authorized branch selection. |
| Mutations | accounting.manage; UPSERT on mapping_key,branch_id (explicit null for global); delete branch override only with confirmation. |
| Status/summary | Missing global mapping warning; no implied posting readiness outside the visible contract. |
| Duplicate/export/bulk | No: no useful contract. |

Read: accounting.view/manage or finance.view/manage. `mapping_key` varchar(50), `branch_id` nullable bigint, `gl_account_id` bigint; unique NULLS NOT DISTINCT. `id` and audit columns not editable. Branch access from AccessSnapshot; unknown branch/account identities never rendered as IDs. No global deletion.

State: load, failure/retry, no results, permission denied, unavailable references; shared editor protects dirty/busy and preserves values upon failure. Unknown keys are displayed verbatim, but new non-catalog keys are not invented.

Checks: repository query/upsert/null and branch delete, permissions, deep link, 360/600/900/1200 directions/themes; CI only. No Supabase writes or live REST/JWT/RLS checks.
