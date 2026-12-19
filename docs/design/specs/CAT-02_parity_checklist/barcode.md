# Barcode tab — no-regression parity checklist

| Existing behavior (source inspection) | Planned shared location | Implemented | Tested |
|---|---|:---:|:---:|
| Search by color, size, SKU, barcode | Shared toolbar search | ☐ | ☐ |
| Color/size/status filters | Shared filter strip | ☐ | ☐ |
| Barcode presence and source (factory/internal) filters | Barcode filter spec | ☐ | ☐ |
| Barcode type filter already exists in query/controller; toolbar exposure gap | Barcode filter spec | ☐ | ☐ |
| Sort color, size, SKU, status and missing-first | Shared sort state; barcode sort spec | ☐ | ☐ |
| Table/cards/grid/matrix display | Fixed view-mode slot + barcode content slot | ☐ | ☐ |
| Scan factory barcode by HID/manual input; retain focus and queued scans | Barcode scan slot using existing Core scan contracts | ☐ | ☐ |
| Add/edit factory barcode manually | Barcode row editor slot | ☐ | ☐ |
| Duplicate preflight via findOwner and local duplicate validation | Existing barcode Cubit/repository | ☐ | ☐ |
| Generate internal barcode for one variant | Barcode row operation | ☐ | ☐ |
| Generate internal barcode for variants missing primary | Barcode generation slot / primary action | ☐ | ☐ |
| At most one active internal barcode per variant | Existing barcode domain validation | ☐ | ☐ |
| Promote internal barcode to primary; retain factory/internal source | Barcode row operation | ☐ | ☐ |
| Clear/retire primary while retaining history rules | Barcode row operation | ☐ | ☐ |
| Distinguish primary vs secondary barcodes | Barcode identity/details cell | ☑ | ☐ |
| Barcode matrix cell edits and long-value display | Barcode matrix extension slot | ☐ | ☐ |
| Print labels; choose fields/layout/copies | Barcode secondary tools + existing print dialog | ☑ | ☑ (barcode button, dialog, label mapping and dispatch tests) |
| Unsupported print and print-failure feedback | Barcode status slot | ☑ | ☑ (button unsupported state and print dispatch failure tests) |
| Bulk generate internal barcodes for eligible selected variants | Shared bulk action bar; typed saved/draft keys | ☑ | ☐ |
| Preserve existing primary barcode during bulk generation | Barcode bulk operation | ☐ | ☐ |
| Draft rows included in selection; persisted-only actions explain skips | Shared selection and operation result | ☐ | ☐ |
| Draft variant preview rows remain visible | Shared rows + barcode column spec | ☐ | ☐ |
| Duplicate, invalid format, no primary, permission, no printable labels, unsupported and failure states | Barcode error/status slot | ☐ | ☐ |
| Loading, empty, retry and pending save notice | Shared stable table shell + barcode status slot | ☐ | ☐ |

## Test inventory

- `barcode_matrix_panel_test.dart`, `barcode_matrix_binding_test.dart`, `barcode_variant_errors_test.dart`.
- `barcode_scan_bar_test.dart`, `barcode_print_button_test.dart`, `barcode_print_dialog_test.dart`, `print_barcode_labels_test.dart`.
- `product_barcodes_section_test.dart`, `sales_units_barcode_filters_test.dart`, `sales_units_tab_filters_test.dart`.
- New tests: typed saved/draft selection, draft skip reason and executed/skipped bulk summary.


## P1 foundation checkpoint

| Foundation item | Implemented | Tested |
|---|:---:|:---:|
| Typed saved/draft RowKey parsing for bulk selection | ☑ | ☐ |
| Draft-ineligible rows counted as skipped with save-first reason | ☑ | ☐ |
| Bulk result reports executed/skipped counts and reasons through MessageViewWidgets | ☑ | ☐ |
| Temporary generic barcode column set and tab spec | ☑ | ☐ |
| Actual barcode body migrated to SalesUnitsTable with compact rows and shared row-edit side panel | ☑ | ☐ |
| Barcode primary action wired into shared toolbar slot | ☑ | ☐ |

## P1 / D9 implementation checkpoint

| Verified checkpoint | Implemented | Tested |
|---|:---:|:---:|
| Barcode variants body uses the shared `SalesUnitsTable` adapter with compact identity/details rows | ☑ | ☑ (widget test with saved and draft barcode variants) |
| Shared identity column and saved/draft row keys are used | ☑ | ☑ (barcode widget test with saved and draft rows) |
| Existing barcode row editor is hosted in the shared side panel | ☑ | ☐ |
| Barcode primary action is wired to the existing generate-internal-for-missing-primary operation | ☑ | ☐ |
| Persisted-only bulk operations parse saved keys; drafts are counted/skipped with a reason | ☑ | ☑ (bulk result and typed-key unit coverage) |

Factory/internal source distinction, duplicate preflight, local duplicate validation, promotion/retirement, scan focus/queue, print labels and failure states remain parity requirements. No uniqueness/RPC change is included in P1.


## P2 implementation checkpoint

| P2 behavior | Implemented | Tested |
|---|:---:|:---:|
| Factory and internal barcode values are displayed as separately labeled values in the variants table | ☑ | ☑ (barcode table widget test) |
| Bulk internal-barcode generation preserves existing primary barcodes and reports ineligible selections | ☑ | ☑ (ProductBarcodesSection generation tests) |
| Bulk barcode deactivation retains history and reports selected variants without active entries as skipped | ☑ | ☐ |
| Factory barcode duplicates are preflighted and the local/server owner SKU is shown when resolvable | ☑ | ☑ (duplicate owner and lookup-failure tests) |
| Database-level factory uniqueness is deferred; rollout procedure is documented in report §10 only | ☑ | ☐ |


## P5 print integration verification

- `SalesUnitsTable` has no print action; it owns row presentation/selection only.
- Barcode printing remains in `BarcodeSectionActions` outside the table and dispatches through `BarcodePrintButton` to the shared `PrintLabelsUseCase`.
- Coverage: `barcode_print_button_test.dart`, `barcode_print_dialog_test.dart`, `barcode_label_spec_test.dart` and `print_barcode_labels_test.dart` cover the button, dialog, output mapping and dispatch/failure path.
- The fixed selection column does not participate in this print path; no additional table-print test was required. Physical printer output remains untested.