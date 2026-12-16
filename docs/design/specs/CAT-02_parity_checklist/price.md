# Price tab — no-regression parity checklist

| Existing behavior (source inspection) | Planned shared location | Implemented | Tested |
|---|---|:---:|:---:|
| Select exactly one price list in header; no clear/all option | Price header slot + shared query priceListId | ☐ | ☐ |
| Header reflects selected list/currency/base-currency status | Price header slot | ☐ | ☐ |
| Price-card print action and unsupported notice | Price secondary tools slot | ☑ | ☐ (dialog/spec and shared use-case are covered; no dedicated header-action dispatch test) |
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
| Actual price body migrated to SalesUnitsTable with draft rows and save-first disabled cells | ☑ | ☑ (shared adapter widget test) |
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
| One source for all/selected price-list scope in SalesUnitsViewController | ☑ | ☐ |
| All/selected bubbles appear once in the price header; no duplicate local scope state | ☑ | ☐ |
| All view has one price column per list | ☑ | ☑ (all-lists overview widget test) |
| Selected-list view has price, effective currency, validity dates, and hasFuturePrice columns | ☑ | ☑ (shared table widget test at 1200px) |
| Cost/average/last-purchase/margin columns are permission-gated | ☑ | ☑ (cost viewer and no-cost permission widget tests) |
| Draft price/cost cells are disabled with save-first tooltip | ☑ | ☑ (shared adapter draft widget test) |
| Per-list price cell rowEdit opens immediate price editor | ☑ | ☐ |
| All-view bulk actions require explicit target-list choice | ☑ | ☐ |
| Bulk set price, percentage change, copy from list, and restore rule pricing | ☑ | ☐ |
| Bulk price dialogs show impact before mutation | ☑ | ☐ |
| Success messages include target list and updated count | ☑ | ☐ |
| Save product now action appears while new draft variants exist | ☑ | ☐ |
| Draft status is visible in price content; price writes remain immediate/separate | ☑ | ☐ |
| Rules table exposes lists, percentage, priority, status and validity | ☑ | ☐ |
| Product-applicable rules are the default filter; shared AppChipSelect is used | ☑ | ☐ |
| Searchable existing-rule picker has Apply, Complete missing, and New rule flows | ☑ | ☐ |
| System rules remain non-editable; applying them creates a product-scoped copy | ☑ | ☐ |
| Matrix controls remain visible, disabled and explain D1 in a tooltip | ☑ | ☐ |
| Scope-owned ProductPricingCubitProvider created in pricing and used by price tab | ☑ | ☐ |
| Quantity tab adopts the same ProductPricingCubitProvider | ☑ | ☐ |
| Shared ProductPricingCubit lifecycle for price and quantity end-to-end | ☑ | ☐ |
| Price-tab badge distinguishes immediate save from unsaved draft | ☑ | ☐ |
| End-date validity field via optional manualValidTo in shared ProductVariantPricing contract/model | ☑ | ☐ |
| Focused P3 regression tests authored/updated | ☑ | ☐ |
| Focused P3 regression tests and full CI pass | ☑ | ☑ (CI run 49725001120, run #11364) |

The implementation column records code changes; the Tested column remains unchecked until CI passes on the latest head. CI #11303 exposed one widget-test failure: the rule-picker AlertDialog requested intrinsic width from its ListView. Commit `307479b3` constrained the dialog width; CI #11321 then exposed a no-raw-numbers architecture failure because that width was a literal. Commit `c5407723` replaced it with the responsive `AppComponentSize.formDialogWidth` token. CI run #11367 on the final PR head and #11368 after merge on the integration branch both passed Analyze, all five shards and CI gate. The price tab badge, shared price/quantity Cubit lifecycle and end-date validity require extension points outside the files owned by this pricing task. P23 now integrates the shared pricing/quantity owner; remaining unchecked price operations stay separate parity requirements.


## P5 print integration verification

- `SalesUnitsTable` has no print action; it owns row presentation/selection only.
- Price-card printing remains in `ProductPricingHeader` / `PricingPriceCardsPrintAction` outside the table and dispatches through the shared `PrintLabelsUseCase`.
- Coverage: `pricing_price_cards_dialog_test.dart` covers the dialog; `pricing_price_card_label_spec_test.dart` covers label mapping; `print_migration_characterization_test.dart` and core use-case/encoder tests cover the shared output contract.
- There is no dedicated test that taps the pricing header action and asserts dispatch. Therefore the action is marked implemented but not fully tested here; do not mark it Tested based on table-adapter tests. The fixed selection column does not alter this action path. Physical printer output remains untested.