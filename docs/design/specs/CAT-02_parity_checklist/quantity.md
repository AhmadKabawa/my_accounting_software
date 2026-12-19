# Quantity tab — no-regression parity checklist

| Existing behavior (source inspection) | Planned shared location | Implemented | Tested |
|---|---|:---:|:---:|
| Requires inventory.view | Quantity tab ControlState/permission status | ☐ | ☐ |
| Read-only quantity; no inventory mutation/save controls | Quantity tab spec disables editing and primary action | ☐ | ☐ |
| Search by color, size, SKU, barcode | Shared toolbar search | ☐ | ☐ |
| Color, size and active/inactive filters | Shared filter strip | ☐ | ☐ |
| In-stock/out-of-stock filter | Quantity filter spec | ☐ | ☐ |
| Sort color, size, SKU, status and lowest quantity first | Shared sort state; quantity sort spec | ☐ | ☐ |
| Table/cards/grid modes according to existing supported layout | Stable view-mode slot | ☐ | ☐ |
| Quantity reads ProductVariantPricing.quantityOnHand | Quantity column set | ☐ | ☐ |
| Color × size quantity matrix | Quantity content extension slot | ☐ | ☐ |
| SKU and color/size/unit identity | Fixed identity column | ☐ | ☐ |
| Notice for newly added unsaved variants | Quantity status slot | ☐ | ☐ |
| Unsaved product/missing controller states | Quantity status slot | ☐ | ☐ |
| Permission denied state | Quantity status slot | ☐ | ☐ |
| Missing/unavailable quantity value remains distinct from zero | Quantity cell display state | ☐ | ☐ |
| Load failure and retry | Shared table shell + quantity status slot | ☐ | ☐ |
| Draft rows remain visible; quantity cells disabled until product save | Shared rows + save-first ControlState | ☐ | ☐ |
| Loading skeleton preserves header/row geometry | Shared SalesUnitsTable loading state | ☐ | ☐ |

## Test inventory

- `quantity_matrix_view_test.dart`, `sales_units_quantity_filters_test.dart`, `sales_units_tab_filters_test.dart`.
- Quantity permission/loading/failure/empty tests under pricing and sales-units.
- New tests: disabled draft quantity cell, fixed identity/selection columns, stable toolbar slots, and independent scroll controllers for concurrently mounted tabs.


## P1 foundation checkpoint

| Foundation item | Implemented | Tested |
|---|:---:|:---:|
| Temporary generic quantity column set and read-only tab spec | ☑ | ☐ |
| Draft quantity cell has disabled ControlState with save-first reason | ☑ | ☐ |
| Actual quantity body migrated to SalesUnitsTable with draft rows | ☑ | ☐ |
| Fixed but disabled selection track for read-only quantity | ☑ | ☑ (Core AppDataView + quantity tab widget tests) |

## P1 / D9 implementation checkpoint

| Verified checkpoint | Implemented | Tested |
|---|:---:|:---:|
| Quantity body uses the shared `SalesUnitsTable` adapter with saved and preview-draft rows | ☑ | ☑ (quantity widget test) |
| Fixed identity and selection columns remain structurally present | ☑ | ☑ (Core AppDataView and quantity widget tests) |
| Selection track is disabled because quantity is read-only | ☑ | ☑ |
| Draft quantity cells are disabled with the save-first reason | ☑ | ☑ (quantity widget test) |
| No inventory mutation/save action was introduced | ☑ | ☐ |

Matrix remains disabled under D1. The pre-existing quantity matrix component is not an active rendering path in the unified table.


## P2/P3 integrated ownership checkpoint

The integrated P23 branch now wires the quantity block to the shared scope-owned `ProductPricingCubitProvider.obtain(scope)` using `BlocProvider.value`. The quantity tab remains read-only, retains draft rows, disables draft quantity cells with the save-first reason, and declares its primary action disabled in the tab spec. Focused widget coverage exists for read-only behavior, permission denial, draft visibility/disabled selection and quantity display. The integrated P23 head passed full CI (#11367) and the target branch passed post-merge CI (#11368). Remaining unchecked items are specific behavior/test gaps, not CI failures.
