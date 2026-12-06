# CAT-02 shared lookup widgets

- `LookupSinglePicker` wraps Core `SearchableDropdown` with remote filtering (`filterLocally=false`) and forwards Core's optional `onAddNew` slot.
- `LookupMultiPicker` wraps Core `AppChipSelect` for small local lists; its optional add-action slot is supplied only when the owning scope allows it.
- `CategorySelectionPicker` uses remote search, a flat paged result set, caller-supplied parent paths, multi-selection, a separate primary-category selection, and retained selected models from previous pages.
- `LookupFilterBar` exposes the real active-only filter and an optional remotely searched parent filter. Clearing either removes that filter; the parent owns the query and refresh.
- Core widgets own keyboard interaction, semantics, minimum hit areas, responsive presentation, and theme colors. Picker widgets do not add a parallel design system.
- The owner must only supply an add-action when `scope.canManage` is true; `QuickAddCoordinator` checks the same capability before launching.
# منتقيات الحقول

التفضيل المعتمد: `LookupPickerField(spec: LookupFieldSpecs.<name>, ...)`.
تعريف الحقل سطراً واحداً في إعدادات مشتركة، والتصفية والفرز من Presets.
