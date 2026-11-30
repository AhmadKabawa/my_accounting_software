# Product Types details UX and sorting audit

## Scope

Reviewed the product-type details page and its linked size-group, attribute, and option-set sections, plus the product-type list sort query on the integration catalog branch.

## Findings and changes

### PT-UX-01 — Empty add pickers disappeared

The three link sections rendered their searchable picker only when the filtered option list was non-empty. When no active master records existed, or when all existing records were already linked, the picker disappeared and only a generic empty state remained.

**Change:** Keep the add picker visible for users with master-data write permission, disable it when there is nothing left to choose, and show a localized explanation below it. The explanation distinguishes:
- no active master records available; and
- all available records already linked to this product type.

The gender/default controls for size-group linking remain hidden when no size group can be added.

### PT-UX-02 — Product type overview lacked hierarchy

The basics section presented the code, description, display order, and status as a plain wrapping group of fields.

**Change:** Reworked the top card into a clearer identity header with a category icon, prominent product-type name, LTR code, status badge, edit action, description, and a separated display-order value. The edit action moves below the identity row so narrow layouts do not squeeze the title. No domain fields or API contracts changed.

The list page already uses the shared CRUD data section with table/cards/grid view modes. The table was simplified by removing its long description column; cards and grid retain the more descriptive card layout, while row actions, status, selection, and navigation remain owned by the shared CRUD component.

### PT-SORT-01 — Usage sorting generated an unsupported PostgREST order expression

The Product Types sort menu exposed a Usage option. Its query builder emitted `order=products.count.asc|desc,...` while `products` is an embedded to-many relationship selected as `products(count)`.

PostgREST documents top-level ordering through embedded relationships for to-one relationships; embedded to-many ordering affects the embedded rows, not the parent rows. Aggregate ordering is also not generally available for an embedded to-many count in this form. Therefore this option can produce a server query error; it is not caused by a malformed value entered by the user.

**Change:** Removed the unsupported Usage sort from the selectable sort fields and from the product-count table header until the backend provides a supported sortable projection (for example, a view or RPC exposing a stable product count column). Kept the supported name and display-order sorts with deterministic ID tie-breakers. No database/schema changes were made.

## Tests added or updated

- Product-type details widget test: all three add pickers remain visible and disabled when there are no available choices; the explanatory message is shown.
- Product-type query test: supported sort parsing and query strings are asserted; the unsupported Usage key is rejected.

## Verification status

- Static source review completed.
- Flutter/Dart formatting, analyzer, widget tests, and platform builds have **not** been run in this environment.
- No live Supabase/PostgREST request was made. Confirm the backend relationship and RLS behavior in the target environment before merging.
- The branch is based on `integration/ui-catalog-all`, not `main`. The repository's `main` branch does not currently contain the full Catalog/Product Types implementation, so this change must be reviewed against the integration branch.
