# Damaged stock

`/inventory/damaged` · read-only list. Show product, SKU, variant label, warehouse and available quantity
from v_stock_available for authorized warehouses of type DAMAGED. No data is written from this page.

| Capability | Decision | Contract |
|---|---|---|
| Search, sort, filters | Yes | Product/SKU; quantity or name; warehouse and branch in URL |
| Summary | Yes | Exact server counts within the authorized and filtered dataset |
| Display modes | Yes | Engine table and phone cards |
| Row actions | Yes | Adjustment with DAMAGE and variant, purchase return, transfer, each gated by its destination permission |
| Add, bulk, copy, delete, export | No | All writes belong to the destination workflows |

Use CrudListScreen, CrudDataSection, AppRowActions and ListQueryStats. Breadcrumb → counts → toolbar →
results on all sizes. Refresh after navigation returns. Preserve loading, retry, empty and filtered-empty
states. Verify route query values and permissions, and 360, 600, 900 and 1200 in both directions and themes.
