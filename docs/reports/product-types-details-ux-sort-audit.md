# Product Types UX and PostgREST sorting audit

## Scope and important boundary

This report covers the available Flutter source on `integration/ui-catalog-all`, the Product Types details/list experiences, the catalog sort/query implementations present in that branch, and a read-only inspection of the connected Supabase project's schema, RLS policies, and recent Data API error logs.

The checked-out repository branch contains Flutter feature roots for access, auth, catalog, home, onboarding, profile, and splash. It does **not** contain the accounting UI/source modules for sales, purchases, inventory, cash, or general ledger, even though corresponding tables exist in the connected Supabase database. Therefore this is not a complete source-code audit of every accounting screen. No code for those missing modules was invented or modified.

## Product Type details tables

### PT-UX-03 — Linked rows lacked CRUD table affordances

**Change:** The linked size-group, attribute, and option-set sections now use a shared lightweight table controller with:
- local text search over the visible identifying fields;
- local ascending/descending sorting on the displayed scalar columns;
- eight rows per page with previous/next navigation;
- multi-row selection and a selected-count action;
- explicit confirmation before bulk unlinking;
- one PostgREST `DELETE ... in.(...)` request per selected link collection, rather than a sequence of independent deletes.

The bulk operation deletes only rows from `product_type_size_groups`, `product_type_attributes`, or `product_type_option_sets`. It does not delete the referenced size group, attribute, option set, or existing products. The database's RLS delete policies for these link tables require `erp.has_permission('masterdata.manage')`.

**Pagination boundary:** These detail link collections are currently fetched as complete lists by the existing details endpoint. Search, sorting, and the eight-row page control therefore operate locally on the fetched collection. They are not server-side pagination. If a product type is expected to have very large link collections, a paginated detail endpoint should be added later.

### PT-UX-01 — Empty add pickers disappeared

The three link sections now keep their searchable add control visible for users with master-data write permission, disable it when no choices remain, and explain whether no active master records exist or all available records are already linked. Size-group gender/default controls are hidden when there is no size group to add.

### PT-UX-02 — Product type overview lacked hierarchy

The overview card now presents the product-type identity, LTR code, status, description, edit action, and display order with clearer hierarchy and narrow-screen behavior.

The product-type list table's description column was restored as a secondary, two-line, ellipsized column. It can be dropped by the responsive table layout when space is constrained. The product count remains visible but is not offered as a sort field.

## Sorting audit and confirmed failures

### How the errors were confirmed

The connected Supabase project was inspected read-only. Its foreign keys confirm the following one-to-many relationships:
- `products.product_type_id -> product_types.id`;
- `product_attribute_values.attribute_id -> attributes.id`;
- `options.option_set_id -> option_sets.id`.

The recent Data API logs showed these sort-related failures (UTC):
- `/rest/v1/product_types`: 17 HTTP 400 errors, `PGRST100`, using `products.count.asc|desc,...` (10 descending, 7 ascending).
- `/rest/v1/attributes`: one HTTP 400 `PGRST100` using `product_attribute_values.count.asc,...`.
- `/rest/v1/attributes`: one HTTP 400 `PGRST118` using `product_attribute_values(count).asc.nullslast,...`.

These are not malformed user-entered values. They are unsupported attempts to sort the parent record set by embedded to-many counts. PostgREST's `PGRST118` explicitly describes ordering by a related table without a many-to-one or one-to-one relationship. See [Supabase PostgREST error codes](https://supabase.com/docs/guides/api/rest/postgrest-error-codes) and [Supabase joins and nesting](https://supabase.com/docs/guides/database/joins-and-nesting).

### Confirmed fixes

- **Product Types:** removed the unsupported Usage sort from the filter menu, query enum, and table header. Name and display-order sorting remain.
- **Attributes:** removed the unsupported Usage/value-count sort from the filter menu, query enum, remote order builder, and table header. Name and data-type sorting remain.
- **Option Sets:** removed the unsupported option-count sort from the filter menu, query enum, and table header. Name sorting remains. The option count itself is still displayed.
- Added regression assertions that the unsupported sort keys are no longer parseable and only supported sort fields are exposed.

A source review of the remaining catalog list-query enums and remote order builders did not identify another to-many count sort field. The recent Supabase error-log window also showed no other `PGRST100`/`PGRST118` paths beyond Product Types and Attributes.

### Other observed API errors (not classified as sorting)

The same log window contained a small number of `PGRST303` authentication failures and one `23505` duplicate-link conflict. They were not changed as part of this sorting repair. The duplicate-link case should be treated as a data/concurrency validation path, not a sort issue.

The Postgres log stream contained one ERROR in the same window, SQLSTATE `23505`; it did not show numeric/date input-conversion SQLSTATEs such as `22P02`, `22007`, or `22003`. This does not prove those cases can never occur, but no such failures were present in the available 24-hour sample.

## Database checks

- Confirmed the Product Type link tables have RLS enabled.
- Confirmed their authenticated DELETE policies require `erp.has_permission('masterdata.manage')`.
- Confirmed foreign keys and primary/unique constraints for the link rows.
- Inspected relevant indexes and used read-only SQL `EXPLAIN` for supported scalar sort expressions.
- No database migration, schema change, or production data mutation was made.

Supabase advisors also surfaced separate security findings involving SECURITY DEFINER views/functions. Those are outside this sort/UX change and should receive a separate security review; they were not modified here.

## Tests added or updated

- Product Type details widget coverage for visible, disabled empty add pickers and their explanatory message.
- Product Type query tests for supported scalar sorts and rejection of the unsupported Usage key.
- Attribute and Option Set query tests preventing unsupported to-many count sorts from being reintroduced.
- Product Type details cubit test for one-request bulk unlink behavior.
- Linked-table widget test covering local search, paging, and bulk unlink confirmation.

## Verification and limitations

- Static source and database metadata review completed for the scope above.
- GitHub Actions is running Flutter format/analyze/tests for the latest branch head; final status must be checked before merge.
- Supabase checks were read-only. No authenticated Flutter/PostgREST request was replayed from the application client.
- The repository does not contain the sales, purchase, inventory, cash, or general-ledger Flutter feature sources, so their client-side sorting/query builders cannot be audited or repaired from this repository state. The database log review did cover Data API errors across the connected project for the available recent log window.
- Changes are on `fix/product-types-details-ux-and-sort`, targeting `integration/ui-catalog-all`, not `main`. The PR remains a draft pending CI and review.
