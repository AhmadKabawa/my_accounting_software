# Screen Design Brief · financial recovery and catalog

Existing routes, confirmations and Core controls. Localized failures, scoped
loading, empty and retry states. No export, duplication or new navigation.

| Surface | Recipe and behavior |
|---|---|
| Purchase invoices and returns | Composite documents. Keep totals, warehouse and cost guards. Create once, recover by user, branch and UUID, reload authoritative lines and quote. |
| Owner payment and transfer | Composite documents. Retain the editor and confirmation. Finance payments and owner transactions for bank vouchers. Finance manage plus both account scopes for draft cancellation with UUID and revision. |
| Inventory count and transfer | Composite document. Warehouse-scoped variant picker with exclusive cursor, active options only, historical lines and category matrix preserved. |
| Party editor | Existing transaction form. Optional code suggestion for parties.manage. Preserve manual input and validation. |
| Product price panel | Existing scoped operation. Server preview with decimal amounts before confirmation. Read-only related history in the product section for pricing.manage and audit.view. |
| Cashier | Existing POS workspace. Apply favorite IDs before pagination, invalidate old reads when filters or scope change. |

Exercise rejected scopes, duplicate and interrupted saves, stale revisions,
empty and later pages, RTL/LTR and narrow and wide layouts. Database release,
real-device checks and live accounting acceptance are separate from CI.
