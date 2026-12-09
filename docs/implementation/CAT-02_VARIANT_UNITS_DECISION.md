# CAT-02 — Selling unit per variant

- `product_variants.unit_id` is the selling unit of a variant (nullable; V16
  "require a unit" stays an open owner decision, so the unit is optional).
- The unit is selected once above the color × size variant matrix and copied
  into every newly enabled combination. It can be changed on an unsaved row.
- A saved row may be assigned a unit only when its persisted `unit_id` is
  NULL. A non-null saved unit remains locked. The UI uses
  `LookupFieldSpecs.unit`, `LookupSinglePickerField`, and a local
  `LookupPickerCubit.fromItems` backed by the variants section's active units.
- The unit remains editable per draft row. The matrix-level selection is only
  the default copied into newly created rows; it does not overwrite existing
  row-specific units.
- Units come from `units` (read, active only). If that lookup fails the editor
  still works with an empty unit list.
- B-57 receives `unit_id` only when set. No unit conversion is exposed in v1.
- Backend decision V16 remains OPEN; no NOT NULL constraint or default unit is
  introduced by CAT-02.
