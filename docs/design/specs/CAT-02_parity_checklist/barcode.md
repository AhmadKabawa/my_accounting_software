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
| Distinguish primary vs secondary barcodes | Barcode identity/details cell | ☐ | ☐ |
| Barcode matrix cell edits and long-value display | Barcode matrix extension slot | ☐ | ☐ |
| Print labels; choose fields/layout/copies | Barcode secondary tools + existing print dialog | ☐ | ☐ |
| Unsupported print and print-failure feedback | Barcode status slot | ☐ | ☐ |
| Bulk generate internal barcodes for eligible selected variants | Shared bulk-edit slot; typed saved/draft keys | ☐ | ☐ |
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
