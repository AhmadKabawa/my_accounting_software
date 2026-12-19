# CAT-02 legacy picker consumer audit

## Scope and method

This audit covers the product-details picker wrappers and the current CAT-02 entry points reviewed on `fix/cat02-product-screen-gaps`. It is a scoped audit, not a repository-wide proof that every exported legacy class has zero consumers. No picker file was deleted.

## Current shared-template consumers

`LookupSinglePickerField` is an adapter over the shared `LookupPickerField` and is not the legacy `AppLookupPicker` wrapper.

| Consumer | Use |
|---|---|
| `wizard/presentation/components/product_wizard_basics_step.dart` | Product type, brand, and origin country |
| `sizes/presentation/sections/sizes_group_picker.dart` | Size-group selection |
| `variants/presentation/sections/variant_matrix_unit_picker.dart` | Variant unit selection |

These consumers route through `LookupPickerField` and `CatalogEntityPickerField`, preserving the shared picker contract.

## Legacy wrappers retained and deprecated

The following widgets are explicitly marked `@Deprecated` and remain exported by `pickers/presentation/pickers.dart` for compatibility:

- `LookupSinglePicker`
- `LookupMultiPicker`
- `LookupFilterBar`
- `CategorySelectionPicker`

The reviewed CAT-02 block entry points and current picker consumers did not show direct calls to these legacy wrappers. Because this audit does not establish a complete repository-wide consumer count, the files and exports are retained rather than deleted.

## Migration rule

New CAT-02 fields must use `LookupPickerField` or the `LookupSinglePickerField` adapter. Category hierarchy remains on its dedicated category-tree flow; it must not be replaced with a semantically unrelated flat lookup. Deletion of the retained wrappers is deferred until a complete repository-wide search, test coverage, and zero-consumer verification are available.
