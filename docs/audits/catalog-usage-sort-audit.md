# Catalog sorting audit

Date: 2026-11-30
Base branch: `vscode`
Working branch: `ahmad/catalog-usage-sort-link-table`

## Scope
Audit limited to existing catalog modules. No database schema, migrations, or data were changed.

## Findings and changes

- **Attributes:** the remote query builder previously emitted `product_attribute_values(count)` as an `order` expression for the Usage sort. This is not a supported scalar PostgREST order target and could cause `PGRST100`/`PGRST118`. Usage sorting is now excluded from the remote order; name/type ordering and deterministic ID tie-breaking remain.
- **Option sets:** the query model exposed `options.count` as a sort column, and the filter/table advertised option-count sorting. This nested aggregate order is not a supported scalar order target. The option-count sort was removed from the selectable sort configuration and the count remains display-only.
- **Product types:** the query plan attempted to order by `products(count)` when usage counts were selected. The Usage sort option is no longer offered, and the query plan excludes usage criteria from remote ordering. Usage counts remain data for display, not a server-side sort key.
- **Regression coverage:** the affected query tests now assert only supported sort fields.

## Existing reusable UI

The repository already contains core widgets `AppDataTable`, `CrudDataSection`, and the generic `CrudListConfig`/CRUD flow system. The product-type relationship panels are detail sub-sections rather than standalone CRUD list screens, so a separate `product_type_link_data_table.dart` has not yet been added or wired in this change. The existing `AppDataTable` is the appropriate core table primitive to compose if those panels are extended with local search, page-size-8 pagination, cross-page selection, and bulk-delete confirmation.

## Verification

- Source audit and targeted query-test updates completed.
- The first Draft-PR CI run failed during `flutter analyze` because the existing `AppStepper` const constructor evaluated `steps.length` in a constant expression. The assertion was moved to the widget build path in a follow-up commit; the rerun is pending.
- The selected-link table wrapper and per-section bulk-delete flow are not implemented in this branch yet; this audit must not be read as claiming that part is complete.
- No database or migration files were changed.
