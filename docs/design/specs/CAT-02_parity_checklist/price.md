# Price tab — no-regression parity checklist

| Existing behavior (source inspection) | Planned shared location | Implemented | Tested |
|---|---|:---:|:---:|
| Select exactly one price list in header; no clear/all option | Price header slot + shared query priceListId | ☐ | ☐ |
| Header reflects selected list/currency/base-currency status | Price header slot | ☐ | ☐ |
| Price-card print action and unsupported notice | Price secondary tools slot | ☐ | ☐ |
| Search by color, size, SKU, barcode | Shared toolbar search | ☐ | ☐ |
| Color, size, status, source, issue, list and permission-gated cost filters | Shared filter strip; price spec | ☐ | ☐ |
| Manual/rule source filters | Price filter spec | ☐ | ☐ |
| Missing price, below cost, missing cost, no-rate issues | Price filter spec | ☐ | ☐ |
| Sort color, size, SKU, status, price, margin, cost | Shared sort state; price sort spec | ☐ | ☐ |
| Table/cards view | Stable view-mode slot | ☐ | ☐ |
| Overview rows read pricesByPriceList | Price SalesUnitsColumnSet | ☐ | ☐ |
| Price, cost, average cost, margin and source columns subject to permission | Price-specific columns + ControlState | ☐ | ☐ |
| Row actions for price and cost values | Price row action/editor slot | ☐ | ☐ |
| Bulk selection and complete-missing-prices action | Shared selection + price primary action | ☐ | ☐ |
| Bulk set selected price / clear automatic price | Price bulk-edit slot | ☐ | ☐ |
| Bulk market-cost entry with eligible currencies | Price bulk-edit slot | ☐ | ☐ |
| Split-button: print price cards, pricing rules, market-cost history and cost correction | Price secondary tools slot | ☐ | ☐ |
| Price matrix with currency-aware input and validation | Price matrix extension slot | ☐ | ☐ |
| Pricing rules add/edit/copy/status/delete; system rules not editable | Existing independent PricingRulesCubit slot | ☐ | ☐ |
| Applicable-only rules filter | Rules slot | ☐ | ☐ |
| Rule outcome, alerts and unavailable-data banners | Price status slot | ☐ | ☐ |
| Price summary and collapsible list tools | Price summary/secondary slot | ☐ | ☐ |
| Immediate-save notice | Price status/notice slot | ☐ | ☐ |
| Base-currency price view read-only | Price cell ControlState | ☐ | ☐ |
| Draft rows visible; price cell disabled until product save | Shared rows + save-first ControlState | ☐ | ☐ |
| Loading, no list, no permission, failure and retry | Shared table shell + price status slot | ☐ | ☐ |

## Test inventory

- `product_pricing_matrix_section_test.dart`: preserve permission/read-only/empty behavior and the required `SizedBox.shrink` cases.
- `product_pricing_cubit_test.dart`, overview, row actions, bulk actions, currency, rules and print tests: preserve pricing semantics.
- `sales_units_price_filters_test.dart`, `sales_units_tab_filters_test.dart`, `product_sales_units_variant_split_button_test.dart`: update only changed toolbar contracts.
- New tests: draft price disabled state, stable toolbar slots, shared table identity and cross-tab state persistence.


## P1 foundation checkpoint

| Foundation item | Implemented | Tested |
|---|:---:|:---:|
| Typed RowKey parsing for selected saved IDs | ☑ | ☐ |
| Preserve draft selection and show save-first draft count in bulk actions | ☑ | ☐ |
| Temporary generic price column set and tab spec | ☑ | ☐ |
| Cost column is included only when canViewCosts is true | ☑ (column contract) | ☐ |
| Actual price body migrated to SalesUnitsTable with draft rows and save-first disabled cells | ☑ | ☐ |
| Price primary action wired into the shared toolbar slot | ☑ | ☐ |

## P1 / D9 implementation checkpoint

| Verified checkpoint | Implemented | Tested |
|---|:---:|:---:|
| Price body uses the shared `SalesUnitsTable` adapter with saved and preview-draft rows | ☑ | ☐ |
| Fixed identity column and shared table controller are used | ☑ | ☑ (foundation/controller tests; adapter widget test pending) |
| One column per displayed price list; cost/average/last-purchase/margin columns are permission-gated | ☑ | ☐ |
| Draft price cells are disabled with the save-first reason | ☑ | ☐ |
| Price primary action is wired to the existing price edit dialog and only accepts saved selected variants | ☑ | ☐ |
| Search/filter/selection state is sourced from the shared controller; independent scroll state is retained | ☑ | ☑ (controller tests; end-to-end tab widget test pending) |

Existing price-row actions, price-card printing, currency behavior, immediate-save semantics and legacy validation remain separate parity items; do not mark them tested from the table adapter alone. Matrix remains disabled under D1.


## P3 implementation checkpoint

| P3 item | Implemented | Tested |
|---|:---:|:---:|
| Price-list scope is read from the shared SalesUnitsViewController query | ☑ | ☐ |
| All/selected list scope controls are presented once in the price header | ☑ | ☐ |
| Price overview columns derive displayed lists from the shared query | ☑ | ☐ |
| Product-applicable pricing rules are the default rules filter | ☑ | ☐ |
| Rules filter uses AppChipSelect instead of two independent buttons | ☑ | ☐ |
| Matrix controls remain visible, disabled and explain D1 in a tooltip | ☑ | ☐ |

The P3 branch has not yet implemented or tested the remaining row/bulk pricing actions, selected-list currency/validity/future-price columns, draft-save action and tab indicator, full rule selection/editor workflow, shared price/quantity Cubit lifecycle, or the requested P3 regression tests. Do not mark the corresponding parity rows complete until implementation and focused tests are both present.
