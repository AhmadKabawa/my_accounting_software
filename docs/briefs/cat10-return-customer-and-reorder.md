# CAT-10 — return customer and reorder policy

## Sales return creation

- Existing composite return document and settlement summary. Show the original customer as a read-only identity for named invoices. For an anonymous invoice expose a return-credit customer only when the server context advertises assignment version 1 and permits search or quick creation.
- Use CoreEntityPickerField with paged, active customer and party results subject to existing customer/party RLS. Reuse the Parties quick-create surface under the independent server permission. Resolve the saved ID after successful creation, keep a selected option across search, and surface loading, denial, retry, and empty results.
- Keep the selected customer in the return draft, including a retry with the same request ID and payload. Send `customer_id` only for anonymous customer credit. Preserve original invoice identity. The backend enforces the credit ceiling and customer eligibility at posting. The form disables credit while the capability, customer or remaining paid ceiling is unavailable.
- Keep the existing document shell, branch/warehouse authorization, original money and rounding, return-action confirmation and receipt route. No additional operation or alternate list shell. No change to existing cash refunds or named-customer payloads.
- Test legacy/denied/eligible contexts, cash and named-invoice omissions, chosen customer snapshot on an uncertain retry, picker states, and use of the current route.

## Product reorder policy

- Settings inside the product work panel. Entry from inventory product disclosure and the contextual inventory action. Product identity and warehouse selector appear before the policy. Warehouse options and edit grants come from the versioned policy response, with the selected scope rechecked before a write.
- Show a default and the source of each variant's effective threshold. Users edit the default or one variant override at a time. Show distinct unset and zero values. Provide explicit removal, and block setting a shared default when active variants use incompatible units.
- Use Core WorkPanelShell, the warehouse entity picker, and a guarded save. Apply-to-all is available for default changes only, shows the exact scope, excludes damaged and read-only warehouses, and sends current expected revisions. Confirm removal and apply-to-all. Keep the same request ID and payload on uncertain submission; re-read on conflict.
- Show actual saved counts and errors. Keep the established B9 row-level route available independently. An absent endpoint or an unsupported version exposes no policy write. No bulk interface for variants, no pretend default, and no new Core surface.
- Test eligibility, revisions, absence/failure, dirty protection, decimal scale, and cross-warehouse rules. Verify the affected route at 360/600/900/1200, RTL/LTR, and light/dark where CI supports it.

### Reorder settings layout and contract

- Entry points are an expanded inventory product row and the inventory actions menu with a selected product on the Balances tab. Both open the same scoped settings task. The existing variant levels action remains available from the menu.
- Reading order at every width: panel title and product identity → «الحد لهذا المستودع» → product default → variant effective thresholds and their sources → scope and impact → fixed save/close controls. Use the existing contextual WorkPanel sheet so the inventory filters, row and page remain in place. Stack the form and let impact wrap on narrow panes. Use Core spacing, field, status and confirmation components.
- Initial warehouse comes from the inventory filter only if it appears in the returned scope. Otherwise ask the user to select one. Show loading, a retryable error, absent/unsupported capability, access denial, no warehouses, no variants and a read-only policy. Show the server's effective values independently of the edit draft. An empty reorder quantity is allowed with a minimum. Removing a default or override is an explicit action. Reuse B9 decimal validation.
- Scope selector, variant inheritance, guarded save, and critical confirmation apply. Tabs, audit links, CRUD bulk/duplicate and list counts are omitted because this task changes one policy at a time. The default operation may target every eligible warehouse. Show the complete target names before confirmation.
- The test project's SQL catalog confirms `get_product_reorder_policy(p_query jsonb)` and `save_product_reorder_policy(p_request jsonb)`, version 1. Selected and batch revisions come from the policy response. Before submission, recheck application access and the immutable draft scope. On an uncertain outcome, retry the same UUID, values and revisions. On a rejected or stale write, refresh the policy and require a fresh edit.
- Verify the actual inventory entry, eligible and read-only warehouses, unset and zero, mixed units, effective source, critical confirmation, immutable retry, and conflict reload. Exercise the panel at 360/600/900/1200 with Arabic/English and both themes. Evaluate focus and long labels using the existing picker and bounded body.
