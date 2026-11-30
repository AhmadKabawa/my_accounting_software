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

The repository already contains core widgets `AppDataTable`, `CrudDataSection`, and the generic `CrudListConfig`/CRUD flow system. `AppDataTable` is the core table primitive and is now composed by `product_type_link_data_table.dart`, a reusable local relationship-table wrapper used by the size-group, attribute, and option-set panels. It provides local search, local column sorting, eight-row pagination, selection retained across pages, and a confirmed bulk-remove action. The existing CRUD entities remain unchanged.

## Verification

- Source audit and targeted query-test updates completed.
- The first Draft-PR CI run failed during `flutter analyze` because the existing `AppStepper` const constructor evaluated `steps.length` in a constant expression. The assertion was moved to the widget build path in a follow-up commit; the rerun is pending.
- Bulk removal is wired through Cubit, repository, and remote data source. Each PostgREST DELETE is constrained by `product_type_id` and an `in.(...)` filter on the relevant link-row key (`id`, `attribute_id`, or `option_set_id`); it targets only the three relationship tables and never the linked master entities.
- Added remote data-source tests asserting endpoint scope, filter keys, ID lists, and the empty-list no-op; added widget tests for eight-row pagination and selection persistence across pages, plus Cubit coverage for bulk size-group removal.
- CI verification remains pending; do not treat this report as evidence of a passing run.
- No database or migration files were changed.
