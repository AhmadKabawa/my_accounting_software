# CAT-02 — Sales Units development report

## Source and authority

- Target branch: `integration/pricing-ui-cat02-sales-units`.
- Foundation branch: `cat02/p1-foundation`.
- The owner supplied the complete CAT-02 development report (D1–D8, P1–P12, sections 6, 7 and 11) and the 299-line engineering inspection supplement. Both were read in full.
- The development report is the decision authority. The inspection supplement is Appendix A only: it records code observations and possible conflicts, not new decisions.
- `CAT-02_product_details.md` is not used as a decision authority. Existing code and tests may be read only to inventory current behavior.

## Owner decisions carried into this foundation

The complete owner-supplied development report (D1–D8, P1–P12, sections 6, 7 and 11) is the authoritative decision source. The earlier note that these decisions were unavailable is superseded.

| Decision | Accepted direction |
|---|---|
| D1 | Disable the matrix in every tab; keep matrix-related controls and the view-mode control visible but disabled with a reason. |
| D2 (amended) | Rename a saved product color/display color with confirmation and display/print warning. Do not change SKU, barcode, prices, IDs, size, unit or protection. Cancel saved-color replacement. Replacement remains draft-only through `updateColor`. |
| D3 | Factory barcodes remain non-repeatable under the current constraint; do not change uniqueness/RPC in this phase. |
| D4 | Show the missing color × size combinations in the “new combinations” strip; no silent generation; retain the 200-combination limit. |
| D5 | Keep Summary as its own tab. |
| D6 | Keep variant generation action visible and disabled with a tooltip when unavailable; preserve SKU/name generation, unit, barcode dialog and cost columns in the main price table. |
| D7 | Pricing rules remain a high-priority editable table below the price table in the same price tab; do not wait for pr07a. |
| D8 | Immediate separate price save is a recommendation marked pending confirmation; do not couple it to product-draft save in this phase. |
| D9 (new) | One shared `SalesUnitsTable` host for variants, price, barcode and quantity, with fixed identity column and selection track. Draft rows remain visible in every tab; persisted-only cells/actions explain “save product first”. |

### P1–P12 traceability

- P1: add a real color editor to the variant row editor; saved color rename follows amended D2, draft color replacement remains draft-only.
- P2: keep saved variant protection; expose the reason and permitted alternative rather than silently locking fields.
- P3: replace conditional removal of controls with stable visible disabled controls (D1).
- P4: preserve the single toolbar action slot and give explicit failure feedback for add/generation actions.
- P5: create `VariantsSectionCubit` once through the shared `ensureVariantsSection` factory.
- P6: use typed `SalesUnitsRowKey` for saved and draft rows; report executed/skipped bulk results and reasons.
- P7: remove duplicate price-list state ownership in later pricing work; do not invent an “all lists” bulk operation without a target list.
- P8: keep the name-keyed matrix disabled under D1; price-list columns are the price-table surface.
- P9: review one `ProductPricingCubit` owner at section scope before consolidating price/quantity lifecycle.
- P10: preserve the independent pricing-rules owner while placing its management table under the price tab as specified in section 7.2.
- P11: clean up unstable labels/default presentation, constrained scrolling and duplicated side-panel layout.
- P12: calculate missing color × size combinations and expose them for explicit review/generation, retaining the existing 200-item guard.

Stage 1 acceptance in the source report is P1, P3, P5, P6, P11 and `SalesUnitsRowKey`. This PR also implements the owner-requested shared-table integration, Core disabled-selection track, price/barcode primary-action adapters and D9 draft visibility. Later-stage pricing-list, rules, matrix, and combinations work is not silently claimed as complete.


## Inspection notes (Appendix A)

### 1. Shared toolbar and filters

Files read:
- `lib/app/features/catalog/products/di/product_sales_units_toolbar.dart`
- `product_sales_units_toolbar_filters.dart`
- `product_sales_units_toolbar_support.dart`
- `details/shared/sales_units/sales_units_view_controller.dart`
- `details/shared/sales_units/sales_units_query.dart`

Observed:
1. Toolbar reads active tab, filters, sorts and view mode from `SalesUnitsViewController`.
2. Existing view modes vary: variants table plus conditional grid; quantity table/cards plus conditional grid; price and barcode have no toolbar view-mode choices.
3. Existing view-mode switcher is rendered only when more than one mode exists.
4. Variant primary action is conditionally rendered for variants and catalog-manage permission.
5. Selection availability varies by tab and permission: variants/barcode catalog management; price pricing/catalog permissions; quantity/summary do not allow selection.
6. Existing tab filters: variants color/size/status/record state/broken references; price source/issues and permission-gated cost issues; barcode presence/source; quantity in/out of stock.
7. Query/controller already has `barcodeType` and `setBarcodeTypeFilter`, but the inspected toolbar filter list does not expose barcode type.
8. Selected row keys are strings; some consumers currently extract only persisted `id:` values.

Potential conflicts recorded in the supplied appendix:
- Stable disabled toolbar slots differ from the current conditional widget creation.
- Barcode type filter exists in query state but is not exposed in the inspected filter list.
- A unified primary action must preserve distinct permissions and domain operations.

### 2. Barcode tab

Files read:
- `barcodes/presentation/sections/barcodes_block.dart`
- `barcodes_block_content.dart`
- `barcodes/presentation/cubit/product_barcodes_section.dart`

Observed:
1. Barcode section is created through `scope.ensure(ProductSectionKey.barcodes, ...)`.
2. It loads when opened unless unsaved changes exist.
3. It observes unsaved variant changes through `VariantsPreviewSlice`.
4. Sources are `factory` (manual factory barcode) and `internal` (generated internal barcode).
5. Factory duplicate preflight calls `findOwner()`; local entries and `validate()` also detect duplicate values.
6. At most one active internal barcode is allowed per variant; bulk internal generation targets rows without a primary barcode; primary/secondary status is distinct.
7. Add/edit/remove are draft operations saved through `scope.onSave`.
8. UI has a barcode action bar, bulk action bar, variants list and a separate generate-internal-for-missing-primary action.
9. Existing barcode selection maps only persisted `id:` keys to selected IDs.

Limits: the appendix did not read every BarcodeDraftActions/BarcodeBulkActionBar/BarcodeVariantsListContent implementation, repository `findOwner()`, or RPC implementation in that pass. No new backend claim is made.

### 3. Price header

Files read:
- `pricing/presentation/sections/product_pricing_header.dart`
- `product_pricing_content_sales_units_body.part.dart`

Observed:
1. Header uses a SearchableDropdown for exactly one price list.
2. It is not clearable and has no “all lists” option.
3. Changing selection calls both `cubit.selectPriceList(list)` and `controller.setPriceListFilter(list.id)`.
4. Bulk price table appears only in selection mode with a selected price list.
5. Bulk edits require one selected price list.
6. Price-card printing is a separate header action and has an explicit unsupported state.

Potential conflict: current header, query controller and overview table each have price-list state assumptions. No “all lists” bulk-edit behavior is inferred.

### 4. Price overview table

Files read:
- `product_pricing_overview_section.dart`
- `product_pricing_overview_section_cells.part.dart`

Observed:
1. Reads `ProductPricingState.pricesByPriceList`.
2. Has local search/filter/view/show-all-lists state.
3. Supports one price list or all lists through local state.
4. Unified mode can show price/data/barcode/quantity columns in this table.
5. Price columns include price lists and permission-gated cost/average-cost/margin; data view shows status; barcode and quantity use passed data/`quantityOnHand`.
6. Row identity is `variantId`.
7. When local filters are disabled, selection is external via `selectedIds` and `onSelectionChanged`.
8. The current table can still display barcode/quantity despite separate tabs existing.

Potential conflicts: multiple price-list state owners; unified table modes overlap with independent tabs; `Set<int>` cannot represent draft rows; current barcode/quantity data model remains `ProductVariantPricing`.

### 5. Pricing Cubit

File read: `pricing/presentation/cubit/product_pricing_cubit.dart`.

Observed:
1. Holds price lists, variants/prices, per-list prices, currencies, pricing rules/results/alerts, market costs/history and approved exchange rates.
2. `load()` loads active lists, selects current/default list, then currency and variants.
3. Uses a generation counter to prevent stale concurrent loads replacing newer results.
4. State includes `selectedVariantIds`.
5. Handles immediate price saves, automatic-price restore, market-cost operations and pricing updates.
6. Price and quantity currently create separate `ProductPricingCubit` instances at their block boundaries.

No assumption is made that the Cubit should be split or shared without lifecycle review.

### 6. Pricing rules section

File read: `pricing/presentation/sections/product_pricing_rules_management_section.dart`.

Observed:
1. Creates its own `PricingRulesCubit` in a `BlocProvider`.
2. Loads by product ID.
3. `applicableOnly` toggles all rules vs applicable rules.
4. Add opens `showPricingRuleEditor`.
5. Row actions support edit, copy, status change and delete.
6. System rules (`isSystem`) do not expose edit.
7. Applicable IDs come from pricing section.
8. Rules UI/state are independent from `ProductPricingCubit`.

Preserve system/user distinction and `canManage`; do not merge Cubit ownership by assumption.

### 7. Price matrix

File read: `pricing/presentation/sections/product_pricing_matrix_section.dart`.

Observed:
1. Matrix derives color/size labels from pricing rows.
2. Empty names are replaced with `notAvailable`.
3. Cell keys use color/size text rather than IDs.
4. Duplicate matches select `matches.first` for initial cell value.
5. Save resolves all matching rows by color/size text and collects their IDs.
6. Disabled cells cannot be enabled.
7. Matrix is currently hidden without management permission, rows or base currency.

Potential conflict: text-key collisions/empty names can merge rows; changing labels affects matrix identity; hiding behavior conflicts with stable disabled slots.

### 8. Quantity tab

Files read:
- `pricing/presentation/sections/product_quantity_sales_units_block.dart`
- `pricing/presentation/widgets/product_quantity_sales_units_tab.dart`

Observed:
1. Uses `ProductPricingCubit`, but the quantity block creates its own instance.
2. Requires `inventory.view`.
3. Unsaved product, missing view controller or missing permission results in a message rather than the table.
4. Quantity is explicitly read-only; there is no inventory mutation/save UI.
5. Reads `ProductVariantPricing.quantityOnHand`.
6. Shows quantity matrix and then table/cards.
7. Search/sort/filters use shared controller query through `SalesUnitsQuantityFilters`.
8. Shows notice for newly added unsaved variants, but they are not editable stock rows.

Do not introduce inventory mutation as part of this UI foundation.

### 9. Tabs and side panel

Files read:
- `shell/presentation/widgets/product_details_page_body.dart`
- `shell/presentation/widgets/product_sales_units_body_layout.dart`
- `products/di/product_details_blocks_di.dart`

Observed:
1. Five tabs: summary, variants, price, barcode, quantity.
2. Shared toolbar is absent from summary.
3. Variants/price/barcode content is resolved from ProductBlockRegistry; quantity uses its explicit block builder.
4. Barcode is registered in the salesUnits stage.
5. Desktop uses `ProductSalesUnitsBodyLayout` with a side panel.
6. Panel reads `scope.desktopSidePanel`, falling back to preview column.
7. Current page clears `desktopSidePanel` on tab navigation.
8. Mobile returns tabs without desktop panel.

Potential conflict: one panel host must preserve tab content and mobile sheet behavior while avoiding the duplicated body layout path.

### 10. Explicit limits from Appendix A

The appendix did not inspect all barcode bulk/edit/error implementations, barcode repository/RPC, all AppDataView/ViewModeSwitcher internals, all ProductPricingCubit consumers, or all tests. It did not run tests or modify code. No conclusion beyond those inspected surfaces is represented as an appendix finding.

### 10.1 Future factory-barcode uniqueness constraint (D3)

This is a documented backend follow-up only. P2 does not create or apply a migration, alter a table/index, or change an RPC.

Before enforcing the D3 non-repeatable factory-barcode rule in the database:

1. Confirm the intended uniqueness scope with the product decision owner (global across products, per product, or another explicit scope). Do not infer the scope from the current UI lookup.
2. Confirm normalization rules used by the write path (including whitespace, punctuation and case) and ensure the database key uses the same canonical value as `BarcodeFormat.normalize`.
3. Audit existing factory-source rows for duplicates under the approved scope and normalization; produce a remediation report before applying any constraint.
4. Decide whether uniqueness applies to all historical rows or only active rows. Preserve barcode history and deactivation semantics; do not silently delete duplicates.
5. Add a database-enforced unique constraint/index for the approved key and scope, with a matching write-path error contract that identifies the owning variant when the backend can resolve it.
6. Add database tests for concurrent duplicate inserts, reactivation of a previously used value, normalization collisions, and permitted internal-barcode behavior.
7. Deploy the migration only after the data audit and tests pass; then verify the client maps the named uniqueness violation to the duplicate-owner message.

Until that follow-up is approved and deployed, the client performs local duplicate checks and backend lookup/preflight feedback, but this is not represented as a database-enforced uniqueness guarantee. The exact constraint name and migration number are intentionally unspecified.

## Foundation contracts introduced

See `docs/archive/reports/CAT-02_progress/p1.md` for exact paths, extension points, tests and remaining integration work. The initial shared contract layer contains typed row identity, selection scope, control state, tab spec, column set, table controller, table host and side-panel host.


## P1 implementation update

The foundation implementation now includes:

- Typed `SalesUnitsRowKey` and saved/draft selection support in variants, price and barcode paths.
- `SalesUnitsTableRow<T>`, `SalesUnitsColumnSet<T>`, fixed identity column/cell, `SalesUnitsTable<T>` and shared table controller.
- Generic temporary column groups for variants/barcode/quantity in `details/shared/sales_units/columns/variants_barcode_quantity_column_sets.dart`; separate price columns/spec in `pricing/presentation/sales_units/price_column_set.dart`. The shared group imports no sibling feature implementation; the variants rename editor is injected by callback.
- Stable three-slot toolbar, failure feedback through `MessageViewWidgets`, shared side-panel host and mobile sheet.
- One `ensureVariantsSection` constructor/registration point.
- Product-scoped color rename through `ProductColorsCubit` and `VariantsSectionCubit`, with saved confirmation and draft/manual-name behavior.
- Draft-inclusive variants bulk activation/deactivation and barcode bulk result summaries.

All four data-tab bodies now use the same `SalesUnitsTable` host when the shared scope controller is present: variants (`VariantDraft`), price (`ProductVariantPricing` plus preview drafts), barcode (`ProductBarcodeVariant`, compact two-line row summary and shared side-panel editor), and quantity (saved quantity rows plus preview drafts). Core `AppDataView`/`AppDataTable` now separate selection-track visibility from enabled state, so quantity retains the fixed selection track disabled. Price and barcode primary actions are registered with the shared toolbar slot. The variants table activates its row key while the row editor is open so the injected color rename cell participates in the shared column set. The shared table uses one selection controller with independent per-tab scroll controllers and tab-specific `PageStorageKey`s; search/filter/sort remain sourced from `SalesUnitsViewController` and each owner’s existing filter adapter. The parity checklist still marks regression tests separately.

## P1 tests and CI update

- Added `sales_units_foundation_test.dart` for RowKey, selection scope, cross-tab filter/selection retention and table-controller selection adaptation.
- Updated `product_colors_cubit_test.dart` for saved/draft rename and validation.
- Updated `variants_section_cubit_test.dart` for saved/draft/manual/generated rename behavior and draft-inclusive bulk activation with protected-row skips.
- Updated `app_data_view_test.dart` to verify a fixed selection track remains visible while disabled.
- Updated `sales_units_tab_widgets_test.dart` to verify a quantity draft row remains visible, has the save-first disabled tooltip, and retains a disabled fixed selection track.
- Remaining UI/regression tests for owner adapters, matrix/pricing matrix, toolbar/split actions, side panel/mobile sheet, row helper text and saved-color dialog/backend rejection are still pending.
- Earlier foundation commit `b4924223b464d707a9e1445b87770f6a297670e0` passed Analyze, all five full-test shards and CI gate. The integrated tab-adapter head is undergoing its own full PR workflow.


## متابعة الفحص والتنفيذ — P23

### إصلاحات CI اللاحقة

- على commit `21c170c208098db375e32ed87e98347d499edcb9`، نجح Analyze وshards 1–4 وفشل shard 0 في `product_pricing_overview_cost_columns_test.dart` عند التحقق من عنوان هامش الربح.
- سبب الفشل لم يكن صلاحية التكلفة أو حساب الهامش؛ كان responsive column priority. كانت أعمدة العملة وتواريخ الصلاحية والتكلفة والهامش ثانوية، فتم إخفاؤها في الجدول المشترك عند عرض 1200px.
- commit `7bebf62ac2e0402221b9258a9c8d19ce71f6b232` رفع أولوية أعمدة العملة، بداية/نهاية الصلاحية، السعر المستقبلي، متوسط التكلفة، آخر سعر شراء والهامش إلى `primary`، مع إبقاء شرط `canViewCosts` على أعمدة التكلفة.
- commit `3c079cf875b6d25863175ea516123e65dfd24d8b` أضاف assertion صريحاً لاختلاف حالة الأحرف بعد trim في اختبار أسماء الألوان.
- تشغيل `49722589505` أُلغي بعد تحريك head؛ لم ينتج عنه CI أخضر. يلزم تشغيل جديد على head `3c079cf...` أو أحدث.
- لا تعتمد نتيجة أي اختبار أو parity حتى اكتمال Analyze والخمسة shards وCI gate على آخر head.

### حالة P1–P12 في تكامل P23

| البند | حالة الكود | حالة الاختبار/الاعتماد |
|---|---|---|
| P1 — foundation وSalesUnits contracts | مدمج في الأساس: RowKey، table/controller، identity، toolbar slots، side-panel host | اختبارات foundation موجودة؛ اختبارات adapter/واجهة متعددة ما زالت غير مكتملة |
| P2 — variants/barcode/quantity | مدمج في P23؛ يشمل التبويبات والعمليات المذكورة في p2 | جزئي؛ عدة عناصر parity للباركود والمتغيرات ما زالت غير مختبرة |
| P3 — pricing | مدمج في P23؛ يشمل scope/list columns، rules، Cubit provider، validity fields | جزئي؛ آخر CI فشل في shard 0 ولم يُعتمد |
| P4 — stable action slot/failure feedback | التنفيذ المشترك موجود | اختبارات فشل الإضافة/تثبيت عدد الأزرار ما زالت بحاجة إلى اعتماد |
| P5 — one variants-section factory | `ensureVariantsSection` نقطة الإنشاء المشتركة موجودة | توجد اختبارات Cubit؛ لا ادعاء باكتمال كل lifecycle/UI states |
| P6 — typed row identity/bulk results | saved/draft RowKey ونتائج executed/skipped موجودة | اختبارات typed keys وbulk موجودة؛ تغطية كل العمليات غير مكتملة |
| P7 — price-list state ownership | price-list scope موجود في shared view controller | اختبار end-to-end لعدم ازدواج الملكية ما زال مطلوباً |
| P8 — matrix disabled per D1 | المصفوفة لا تُعرض كمسار تحرير فعّال، وسبب التعطيل في tab specs | اختبار شامل لظهور كل عناصر التحكم المعطلة في كل التبويبات ما زال مطلوباً |
| P9 — shared ProductPricingCubit lifecycle | `ProductPricingCubitProvider.obtain(scope)` مشترك بين السعر والكمية | اختبار provider lifecycle موجود؛ CI النهائي لم ينجح بعد |
| P10 — pricing rules independent owner under price tab | PricingRulesCubit مستقل وجدول القواعد في سياق السعر | توجد اختبارات للقواعد؛ لا اعتماد نهائي من CI |
| P11 — side panel/layout cleanup | shared side-panel host، desktop layout، mobile sheet موجودة | اختبارات end-to-end لكل من preview/rowEdit/bulkEdit والجوال والتبويبات الأربعة ناقصة |
| P12 — combinations/200 guard | calculator وnew-combinations flow موجودان، مع إعادة تفعيل غير النشط | اختبارات empty/partial/inactive/>200 موجودة؛ اختبار end-to-end لتفعيل الصف غير النشط ما زال مطلوباً |

### بنود بانتظار المالك

- D3: تحديد نطاق uniqueness للباركود المصنعي وقواعد التطبيع والتاريخ قبل أي قيد قاعدة بيانات؛ خارج هذا الفرع.
- D8: تأكيد توصية فصل الحفظ الفوري للسعر؛ لا تغيير backend ضمن هذا PR.
- لا backend أو migration أو Supabase تغيير في P23.


## P23 regression evidence update

- `product_pricing_overview_cost_columns_test.dart` now exercises the shared table with an explicit view/table controller. It checks cost columns for permitted users, absence for users without cost permission, selected-list currency/validity/future-price columns, and draft visibility/save-first disabled state. Responsive priority fix is in commit `7bebf62ac2e0402221b9258a9c8d19ce71f6b232`.
- `product_colors_cubit_test.dart` now explicitly checks a duplicate after both trim and case-fold (`' rEd '`) in addition to the empty-name and ordinary duplicate cases.
- `variants_responsive_test.dart` now creates a draft combination from a new preview color/size and verifies the draft identity row in the actual variants SalesUnitsTable.
- `barcodes_block_content_view_test.dart` now includes a temporary barcode variant and verifies that the draft SKU appears in the actual barcode SalesUnitsTable.
- CI run `49725001120` (#11364) on head `4e5ee240a2e29835b67bbd6febe7f3a00d02a1eb` passed Analyze, shards 0–4 and CI gate. The previous run `49723969388` failed only because the new variants test used a broad text finder that matched three distinct labels; the assertion was narrowed to the exact identity cell and the subsequent full run passed.
- Remaining unverified UI behavior: saved-color confirmation/warning dialog and homogeneous bulk rename; end-to-end desktop preview/rowEdit/bulkEdit and mobile-sheet behavior across all four tabs; remaining legacy barcode/variant/quantity operations listed in the parity checklists. Do not claim these as tested until dedicated tests and CI pass.


## CAT-02 P23 merge and post-merge verification

- PR #220 merged by squash into `integration/pricing-ui-cat02-sales-units` at `7f20542b81dc102f042726d9a521de5960b48b3c`.
- Final PR-head CI: run `49726071788` (#11367), Analyze, all five shards and CI gate passed.
- Post-merge integration-branch CI: run `49727017628` (#11368), Analyze, all five shards and CI gate passed. No post-merge test failure remains.
- Added draft-row coverage to both variants and barcode shared-table widgets. The pricing widget test covers permission-gated cost columns and save-first draft cells; the quantity widget test covers read-only and draft disabled cells.
- PR #218 remains open/Draft and has no overlapping changed paths with #220. PR #219 remains open/Draft on `feat/print-core-foundation`; one shared localization file has non-overlapping enum additions in the two patches (`priceCardsRoll` for print vs price currency/validity/bulk keys for CAT-02). No textual hunk conflict is visible; reassess when the print PR is retargeted/merged. Neither print PR was changed.
- Outstanding owner decisions: D3 database uniqueness scope/normalization and D8 confirmation of separate immediate-save recommendation. No backend, migrations or Supabase data were changed.
- Outstanding test-only gaps: saved-color warning/count UI and homogeneous bulk rename; end-to-end desktop/mobile side-panel mode coverage across all four tabs; remaining legacy parity rows still unchecked in the four parity checklists.
