# Products list screen

The catalog products list uses the shared CRUD list and data-view components.

## Available presentation and navigation

- Table, cards, and grid layouts share the same product query and selected view preference.
- Search covers product name, model code, and active barcodes.
- Filters include product type, brand, and lifecycle status. Active filters are reflected in the URL and can be removed individually.
- Sorting supports product name, creation date, and last update date. The table date columns use the same query sort fields.
- Selecting a row opens its product details. The row overflow also exposes an explicit View details action.

## Catalog summary

The summary displays the total product count and counts for draft, published, and archived products. Counts are fetched independently of the current page and active list filters, using paginated total counts rather than the number of rows currently rendered. If one or more summary requests fail, unavailable values are shown as an em dash and a localized warning is displayed.

## Bulk selection

Bulk selection currently provides a non-mutating action to copy selected product names to the clipboard. It deliberately does not expose bulk publish, archive, or delete operations.

Product publishing is guarded by the database's product publish trigger and its server-side validation rules. Do not bypass those rules with direct status updates. Add a dedicated domain use case and server-supported operation before exposing lifecycle-changing bulk actions.

## Data contract

The list reads product creation and update timestamps and the related color count along with the existing product, brand, type, category, variant, and primary image fields. These are read-only projections; this screen does not introduce schema migrations.
