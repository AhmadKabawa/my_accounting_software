# Field coverage — CAT-02 Step 2 / CAT-01 Products List

Feature: `catalog/products` (read-only list foundation)  
DATA_MODEL source/version: `docs/backend/DATA_MODEL.md` on `vscode`; product decisions from `docs/product/CAT-02_product_details.md` (D-02-04, D-02-13, V6).

| field | type | required | default | create | edit | list | search/filter/sort | statistics | related feature/entity | display decision & reason |
|---|---|---:|---|---|---|---|---|---|---|---|
| products.id | bigint | yes | identity | — | — | row identity only | barcode result join | no | products | Used as stable row ID; not displayed. |
| products.name | varchar(250) | yes | — | — | — | yes | search, name sort | no | products | Primary visible identity. |
| products.slug | varchar(250) | yes | — | — | — | no | no | no | products | Unique route/store identifier; not useful to the operational list. |
| products.product_type_id | bigint | yes | — | — | — | joined name | filter | no | product_types | Show active type name; filter by ID. |
| products.brand_id | bigint | no | null | — | — | joined name | filter | no | brands | Nullable; show localized unavailable label when absent. |
| products.origin_country_id | bigint | no | null | — | — | no | no | no | countries | Lookup contract only for product editor; not part of CAT-01 list. |
| products.authenticity_status | varchar(20) | no | unknown | — | — | no | no | no | products | Product detail concern; omitted from list to avoid extra column. |
| products.description | text | no | null | — | — | no | no | no | products | Detail/editor content, not list content. |
| products.model_code | varchar(100) | no | null | — | — | yes | search | no | products | Displayed LTR; included in server search. |
| products.status | varchar(20) | no | draft | — | — | badge | filter | no | products | Draft/published/archived are visible and filterable; no status mutation here. |
| products.created_at | timestamp | yes | now() | — | — | no | sort | no | products | Sort option only; existing-row historical accuracy is limited by DATA_MODEL note. |
| products standard audit/sync fields (+std) | standard | varies | DB-managed | — | — | no | no | no | products | Audit/sync metadata stays server-managed and is not exposed in CAT-01. |
| product_categories.product_id | bigint | yes | — | — | — | relation | no | no | product_categories | Join key only. |
| product_categories.category_id | bigint | yes | — | — | — | primary category name | no | no | categories | Only the primary category is shown. |
| product_categories.is_primary | boolean | no | false | — | — | relation predicate | no | no | product_categories | Embedded relation is constrained to the primary category. |
| product_variants.id | bigint | yes | identity | — | — | no | no | no | product_variants | Not shown individually in list. |
| product_variants.product_id | bigint | yes | — | — | — | relation | no | no | products | Join key for count. |
| product_variants.sku | varchar(100) | yes | — | — | — | no | no | no | product_variants | SKU belongs to variant/detail workflows. |
| product_variants.variant_key | varchar(200) | yes | — | — | — | no | no | no | product_variants | Internal uniqueness key. |
| product_variants.variant_name | varchar(250) | no | null | — | — | no | no | no | product_variants | Detail/variant workflow. |
| product_variants.unit_id | bigint | no | null | — | — | no | no | no | units | Not a product-list field. |
| product_variants.is_default | boolean | no | false | — | — | no | no | no | product_variants | Not a list field. |
| product_variants.is_active | boolean | no | true | — | — | no | no | no | product_variants | Variant lifecycle belongs to CAT-02 details. |
| product_variants.created_at | timestamp | yes | now() | — | — | no | no | no | product_variants | Not shown. |
| product_variants.size_id | bigint | no | null | — | — | no | no | no | product_sizes/sizes | Size systems belong to product details. |
| product_variants.product_color_id | bigint | no | null | — | — | no | no | no | product_colors | Color composition belongs to product details. |
| product_images.id | bigint | yes | identity | — | — | no | no | no | product_images | Relation key only. |
| product_images.product_id | bigint | yes | — | — | — | relation | no | no | products | Join key. |
| product_images.image_url | varchar(500) | yes | — | — | — | primary image | no | no | Storage/product-images | Public object path is resolved through AppConfig base URL and the public bucket; only primary image is displayed. |
| product_images.image_type | varchar(20) | no | other | — | — | no | no | no | product_images | Other image types are detail/gallery content. |
| product_images.alt_text | varchar(250) | no | null | — | — | no | no | no | product_images | Current list uses localized generic image semantics; per-image alt text can be adopted in the details/gallery step. |
| product_images.is_primary | boolean | no | true | — | — | relation predicate | no | no | product_images | Only the primary image is selected. |
| product_images.sort_order | integer | no | 0 | — | — | no | no | no | product_images | Gallery ordering is outside the list. |
| barcodes.id | bigint | yes | identity | — | — | no | no | no | barcodes | Join row identity only. |
| barcodes.variant_id | bigint | yes | — | — | — | no | no | no | product_variants | Resolves barcode to product through variant. |
| barcodes.barcode | varchar(100) | yes | — | — | — | no | search | no | barcodes | Secondary server lookup; matching product IDs are merged into the name/model-code OR query. |
| barcodes.barcode_type | varchar(20) | no | EAN13 | — | — | no | no | no | barcodes | Not a list field. |
| barcodes.is_primary | boolean | no | false | — | — | no | no | no | barcodes | Not needed for search. |
| barcodes.is_active | boolean | no | true | — | — | no | search predicate | no | barcodes | Inactive barcodes are excluded from search. |
| product_types.id/name/code/description/is_active/sort_order | lookup | mixed | — | — | — | name only | name sort; active lookup filter | no | product_types | The list shows name; other fields are editor/lookup metadata. |
| brands.id/name/slug/logo_url/description/is_active/created_at | lookup | mixed | — | — | — | name only | name sort; active lookup filter | no | brands | The list shows name; logo/description/slug are not extra columns. |
| categories.id/parent_id/name/slug/description/image_url/sort_order/is_active | lookup/tree | mixed | — | — | — | primary name only | no | no | categories | Tree hierarchy and image are not flattened into extra filters or columns. |
| countries.id/name/code/is_active | lookup | yes | — | — | — | no | no | no | countries | Contract exists for the product editor; not rendered in CAT-01. |
| genders.id/name/code/is_active/sort_order | lookup | yes | — | — | — | no | no | no | genders | Contract exists for the product editor; not rendered in CAT-01. |

## List projection

- Server page: products plus brand, product type, primary category, variant count and primary image.
- Search: product name/model code; barcode IDs are obtained from active `barcodes` joined through `product_variants.product_id`, then merged into the product OR filter.
- Filters: active product types, active brands, and product status.
- Sort: name and created_at; page sizes: 10, 25, 50, 100.
- No list statistics, no writes, no bulk actions, and no create/edit/delete actions in this step.
- No fields are silently synthesized; nullable relations display the localized unavailable value.


## CAT-02 descriptive associations — P9 coverage update

The product editor uses the existing multi-value lookup contracts and the existing B-57 `descriptive` payload. Each association is stored in its own product link table; no lookup table or schema is changed.

| Product field | Selection | Persisted association | B-57 key | Quick Add permission |
|---|---|---|---|---|
| Age groups | multiple | `product_age_groups.age_group_id` | `descriptive.age_groups` | `masterdata.manage` |
| Seasons | multiple | `product_seasons.season_id` | `descriptive.seasons` | `masterdata.manage` |
| Collections | multiple | `product_collections.collection_id` | `descriptive.collections` | `masterdata.manage` |
| Sports | multiple | `product_sports.sport_id` | `descriptive.sports` | `masterdata.manage` |
| Tags | multiple | `product_tags.tag_id` | `descriptive.tags` | `masterdata.manage` |
| Materials | multiple | `product_materials.material_id` + `percentage` + `is_primary` | `descriptive.materials` | `masterdata.manage` |
| Fabric types | multiple | `product_fabrics.fabric_type_id` + `is_primary` + `notes` | `descriptive.fabrics` | `masterdata.manage` |
| Care instructions | multiple | `product_care_instructions.care_instruction_id` + `sort_order` + `notes` | `descriptive.care_instructions` | `masterdata.manage` |

The eight existing `LookupFieldSpecs.*` are reused. Their current selection-mode default is single, so the descriptive consumer adapts each spec with `copyWith(selectionMode: multi)` to match the documented many-to-many product relations; the shared specs and shared picker implementation remain untouched.

Product editing is independently gated by `catalog.manage` through `ProductDetailsScope.readOnly`. Quick Add is exposed only when the server-backed `AccessCubit` also grants `masterdata.manage`; `QuickCreatePermissions` maps all eight corresponding `QuickCreateKind` values to that permission. The backend B-57 remains the write authorization boundary.

Materials composition follows the explicit schema contract: `percentage numeric(8,4)`, `percentage > 0 AND percentage <= 100`, one optional primary material per product, and the deferred `check_materials_total()` trigger. The documented trigger permits a total of 0 or 100; with one or more selected materials, the editor validates complete positive percentages totalling 100. Empty materials remain valid. No primary material is required. Fabric primary is optional and follows the existing one-primary index. No migration or RPC change is introduced.

Verification status for this branch is recorded in `docs/archive/reports/PRODUCT_CLASSIFICATION_MATERIALS_REPORT.md`; no item is marked DONE before the final PR-head CI is green.
