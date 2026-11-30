# CAT-02 Step 2 analysis card — Products List (CAT-01)

## User flow
- Authenticated user opens Catalog → Products.
- The screen loads a server-paginated list; desktop uses a table, compact widths use product cards.
- User searches by product name, model code or active barcode; filters by product type, brand and status; sorts by name/created_at; changes page/page size.
- Query state is reflected in the route URI so refresh/deep-link/navigation restoration can rehydrate the list.
- The list is read-only in this step. No create/edit/delete/bulk/row activation control is rendered until CAT-02 provides real destinations.

## Data projection
- Product identity: name, model_code, status.
- Related display values: brand name, product type name, primary category name, variant count, primary image.
- Barcode search: active barcodes → product_variants.product_id → products.id.
- Product image paths: public `product-images` bucket, resolved from the documented `products/<id>/<uuid>.<ext>` path.
- Lookups: active product types and brands for list filters; countries, categories and genders contracts are available for later product-detail steps.

## Decisions
- Read access follows authenticated router gate and documented SELECT RLS; no `catalog.manage` gate is applied to reading.
- `catalog.manage` remains the write permission; this screen has no write flows.
- Reuse `CrudListScreen`; add only generic optional Core callbacks/capabilities needed for query URL sync, page-size changes and hiding unavailable add/row actions.
- Use `QuickCreateLauncher` as a feature-independent Core contract; no feature-to-feature Repository/Cubit imports.
- Use server pagination/search/filter/sort; no client-side fake dataset and no new RPC/view.

## Deferred by design
- Product details/create routes and row navigation: CAT-02 later step/P3.
- Image upload/attach/delete/reorder: image workflow is CAT-02 Step 9; this step only renders the existing primary image.
- Live RLS/PostgREST verification: no Supabase environment is available.
- The existing-row `created_at` caveat documented in DATA_MODEL remains unchanged.
