# CAT-02 shared lookup widgets

- `LookupSinglePicker` wraps Core `SearchableDropdown` with remote filtering (`filterLocally=false`).
- `LookupMultiPicker` wraps Core `AppChipSelect` for small local lists.
- `CategorySelectionPicker` uses remote search, a flat paged result set, caller-supplied parent paths, multi-selection, and one primary category among the selected items.
- Core widgets own keyboard interaction, semantics, minimum hit areas, responsive presentation, and theme colors. Picker widgets do not add a parallel design system.
