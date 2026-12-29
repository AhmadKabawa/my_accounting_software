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
