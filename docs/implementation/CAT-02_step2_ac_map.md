# CAT-02 Step 2 — CAT-01 acceptance mapping

This map tracks implementation evidence. A row is complete only when its named
test exists and passes in GitHub Actions.

| Criterion | Requirement | Evidence in this step | Status |
|---|---|---|---|
| CAT01-AC1 | Route /catalog/products is registered and protected by the app session gate | ProductsRoutes, catalog route aggregation and route registry | Implemented; route assertion pending |
| CAT01-AC2 | Server-paginated product models | ProductsRemoteDataSourceImpl uses getPaginated | Implemented; fake API pagination test pending |
| CAT01-AC3 | Product identity and status fields | ProductModel and Product entity | Implemented; model test added |
| CAT01-AC4 | Brand, product type, primary category and variant count | PostgREST select and typed relation mapping | Implemented; relation-shape test added |
| CAT01-AC5 | Server search by name, model code and barcode | escaped ilike plus barcode-to-product lookup via barcodes → product_variants | Implemented in source; PostgREST behavior test pending |
| CAT01-AC6 | Product type, brand and status filters | active lookup queries, SearchableDropdown controls and server query filters | Implemented; widget test pending |
| CAT01-AC7 | Name and created-at sorting | ProductListQuery and server order mapping | Implemented; query test pending for created-at |
| CAT01-AC8 | Desktop table and mobile cards | AppDataView with ProductCard | Implemented; responsive matrix pending |
| CAT01-AC9 | Loading, empty, no-results, error and permission denied | AppDataView states and Failure message keys | Partial; explicit 403 presentation test pending |
| CAT01-AC10 | Read authenticated; write catalog.manage only | Route is behind app session redirect; CAT-01 uses CrudListScreen with showAddAction=false until a real CAT-02 create route exists | RLS/API verification pending |
| CAT01-AC11 | Arabic/English and RTL/LTR | ProductsKeys registered in key_registry | Registration done; localization and widget matrix tests pending |

## Verification boundary

No Flutter or Supabase commands were run by the implementation agent. Live
RLS, PostgREST embedded relation behavior and visual Responsive/RTL behavior
must be verified by CI and authenticated backend testing. The product image
field is mapped, but image rendering is intentionally withheld until the
image_url path-versus-public-URL contract is confirmed in the product flow.
