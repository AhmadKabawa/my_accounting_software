# CAT-02 Step 2 — CAT-01 acceptance mapping

This map tracks implementation evidence. A row is complete only when its named
test exists and passes in GitHub Actions.

| Criterion | Requirement | Evidence in this step | Status |
|---|---|---|---|
| CAT01-AC1 | Product image, name, model code, status, brand and variant count | Primary Storage object path resolves to public product-images URL; table/card identity and status/brand/count | Implemented; resolver and model tests added |
| CAT01-AC2 | Server-paginated product models | ProductsRemoteDataSourceImpl uses getPaginated | Implemented; fake API page/limit request test added; CI pending |
| CAT01-AC3 | Product identity and status fields | ProductModel and Product entity | Implemented; model test added |
| CAT01-AC4 | Missing brand/category/image must not break the row | Nullable relation mapping, localized unavailable value and image fallback | Implemented; model and resolver tests added |
| CAT01-AC5 | Server search by name, model code and barcode | escaped ilike plus barcode-to-product lookup via barcodes → product_variants | Implemented in source; PostgREST behavior test pending |
| CAT01-AC6 | Product type, brand and status filters with removable chips | active lookup queries, SearchableDropdown controls, active chips and server query filters | Implemented; widget test pending |
| CAT01-AC7 | Name/created-at sorting and 10/25/50/100 page sizes | CrudSortConfig, AppPaginationBar page-size callback and server query | Implemented; cubit and route query tests added |
| CAT01-AC8 | Desktop table and mobile cards without overflow | CrudListScreen + AppDataView/ProductCard responsive matrix | Test added; CI result pending |
| CAT01-AC9 | Loading, empty, no-results, error and permission denied | CrudListScreen error state maps PermissionFailure to translated failure banner | Partial; permission failure state is tested as non-empty/error; explicit 403 copy assertion pending |
| CAT01-AC10 | Read authenticated; write catalog.manage only | CrudListScreen; showAddAction=false; no edit/delete/bulk flows; session gate and RLS | Code path implemented; live RLS verification pending |
| CAT01-AC11 | Search/filter/sort/page/page-size query state survives refresh/navigation; Arabic/English and RTL/LTR | ProductsRoutes query parse/serialize, CrudListScreen query listener and responsive locale matrix | Implemented in code; CI result pending |

## Verification boundary

No Flutter or Supabase commands were run by the implementation agent. Live
RLS, PostgREST embedded relation behavior and visual Responsive/RTL behavior
must be verified by CI and authenticated backend testing. Product image paths follow CAT-02 V6 (`products/<id>/<uuid>.<ext>`) and are resolved to the documented public `product-images` bucket. No upload or write is part of this step.
