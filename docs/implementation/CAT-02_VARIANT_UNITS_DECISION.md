# CAT-02 — Selling unit per variant

- `product_variants.unit_id` is the selling unit of a variant (nullable; V16
  "require a unit" stays an open owner decision, so the unit is optional).
- The unit is chosen **once** in the create panel and copied to every variant
  added afterwards; it can be changed per row while the row is still unsaved.
  Saved rows stay locked (P7 fail-closed rule) and keep their unit.
- Units come from `units` (read, active only). If that lookup fails the editor
  still works with an empty unit list.
- B-57 receives `unit_id` only when set. No unit conversion is exposed in v1.
