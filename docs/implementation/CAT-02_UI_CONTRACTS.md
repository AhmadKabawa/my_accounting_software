# CAT-02 UI contracts — P1 foundation

This document is the stable hand-off contract for P2–P16. It describes the current Flutter boundary only; it does not claim that PostgREST/JWT, Storage HTTP, or production RLS has been verified.

## Shared source

All shared contracts live in `lib/app/features/catalog/products/details/shared/product_details_contracts.dart`:

- `ProductSection`, `ProductSectionKey`, `SectionIssue`
- `ProductDraftRegistry`, `ProductDraftCoordinatorCubit`, `ProductDraftCoordinatorState`, `SaveStatus`
- `ProductDetailsEvents` and typed events
- `ProductPreviewHub` and typed preview slices
- `ProductDetailsScope`
- `ProductDetailsLocation`
- `ProductStage`, `ProductStageGroup`, `ProductBlockSpec`, `ProductBlockRegistry`

The file is intentionally the only shared contract dependency between sibling details owners. A sibling must not import another sibling's presentation, data, or Cubit implementation.

## Section lifecycle

1. The shell asks `ProductDetailsScope.ensure(key, factory)` for a section when its block is first opened.
2. The factory creates the section once. The scope retains it for the life of the product page and registers it in `ProductDraftRegistry`.
3. The coordinator asks registered sections for `isDirty`, `dirtyChanges`, `validate()`, and `buildPayload()`.
4. The registry collects only dirty sections and flattens each section's `buildPayload()` into the overall B-57 payload. A section may own more than one top-level key (for example `attributes` plus `option_values`); its primary `ProductSectionKey.payloadKey` must be present, and duplicate top-level keys are rejected. Omitted sections are not sent.
5. The coordinator blocks save when there are validation issues, no dirty sections, or no baseline timestamp. It captures the submitted payload snapshot before the RPC so edits made during the request are not mistaken for saved data. It sends one `ProductDefinitionSaveCommand` through the existing `SaveProductDefinitionUseCase`.
6. The command carries the exact `DateTime` baseline. The existing data source alone converts it to UTC ISO-8601.
7. On success, the registry calls `onSaved(result, submittedPayload: sectionSnapshot)` for a submitted section when at least one of its submitted top-level keys appears in `result.appliedSections`; the actual callback signature is `void onSaved(ProductDefinitionSaveResult result, {required Map<String, Object?> submittedPayload})`. The submitted snapshot lets each owner preserve edits made while the RPC was in flight. Storage cleanup paths are handed to the injected cleanup callback only after the RPC succeeds; products DI provides the authenticated `ProductStorageCleanupImpl` adapter for the `product-images` bucket.
8. ERP30 maps to `SaveStatus.conflict`; all dirty section instances remain alive. Other failures map to `SaveStatus.error`.
9. `discard()` is explicit and local; it does not issue a backend write.

A block must not implement its own save call. Product metadata, variants, barcodes, and image metadata use the shared B-57 definition save unless a later, separately approved specification explicitly assigns an immediate operation.

## Block ownership

| Block | Owner folder | Prompt owner | ProductSectionKey | StepStatusSlice |
|---|---|---:|---|---|
| 01.1 BasicInfoBlock | `basic` | P4 | `header` | 1 |
| 01.2 CatalogPlacementBlock | `basic` | P4 | `categories`, `genders` | 2 |
| 01.6 AdvancedSettingsBlock | `basic` | P4 | `header` | 1 |
| 01.3 ProductDescriptionBlock | `descriptive` | P9 | `header` | 1 |
| 01.4 MaterialsCompositionBlock | `descriptive` | P9 | `descriptive` | 7 |
| 01.8 DescriptiveClassificationBlock | `descriptive` | P9 | `descriptive` | 7 |
| 01.5 TypeAttributesBlock | `attributes` | P10 | `attributes` | 7 |
| 02.1 ColorPaletteBlock | `colors` | P5 | `colors` | 3 |
| 02.2 AddColorBlock | `colors` | P5 | `colors` | 3 |
| 02.3 SizesSelectionBlock | `sizes` | P6 | `sizeGroups`, `sizes` | 4 |
| 03.1 VariantsBlock | `variants` | P7 | `variants` | 5 |
| 03.2 BarcodesBlock | `barcodes` | P8 | `barcodes` | 6 |
| 04.1 ImagesBlock | `images` | P11 | `productImages`, `colorImages` | 7 |
| 05.1 ReviewBlock | `publish` | P12 | all loaded sections (read-only aggregation) | 8 |
| ProductPreviewColumn | `preview` | P13 | none (subscribes to preview slices) | derives all eight steps |

P3 owns the shell and the visual frame around each `ProductBlockSpec`; it does not own block content. P13 owns the preview column and publishes no writes.

## Visual stages and stage-one groups

The five visual stages follow UI Build Spec §10 and do not replace the six functional tabs:

1. `identity`: `basic`, plus `details/descriptive` and `details/attributes`.
2. `configuration`: `colors` and `sizes`.
3. `salesUnits`: `variants` and `details/barcodes`.
4. `visualContent`: `details/images`.
5. `review`: `review`.

The first stage has navigation groups (`ProductStageGroup`): `identity` = 01.1; `classification` = 01.2/01.4/01.8; `description` = 01.3; `attributes` = 01.5; `advanced` = 01.6; `productType` = 01.7. These are grouped content anchors, not extra routes, tabs, or Cubits. On the current implementation branch, 01.3 is the already-shipped ProductDescriptionBlock and is preserved; the separately registered classification block uses the new ID 01.8 to avoid replacing or modifying the description editor.

## ProductBlockSpec

Every block spec has a stable `id`, `tab`, optional `section`, `order`, `builder`, `titleKey`, `descriptionKey`, optional `badgeKey`, stable `anchorId`, `stage`, and optional `stageGroup`. The current save mode is `ProductBlockSaveMode.definition`; there is deliberately no `appliesImmediately` flag.

The registry rejects duplicate block IDs. The shell obtains blocks with `forLocation(location)` and renders them in ascending order.

## Localization and DI

Each owner adds its own `AppKey` enum under its `presentation/localization` folder. Add that enum to the existing `key_registry.dart` under the CAT-02 details marker; do not create a second key registry. Each owner exposes one empty `register<Owner>Di()` entry point; the products composition root calls each entry point exactly once. The products composition root registers the shared block inventory separately. P1 freezes `key_registry.dart`, `app_di.dart`, `route_registry.dart`, and `products_routes.dart` for later prompts.

## Error contract

| Condition | Coordinator state | User-facing mapping |
|---|---|---|
| Validation issue | idle; issues retained with section/field | `SectionIssue.messageKey` |
| ERP30 | conflict; dirty edits retained | `ErpErrorKeys.productVersionConflict` |
| Any other Failure | error; dirty edits retained | `Failure.messageKey` |
| Successful B-57 response | saved; baseline becomes response `updatedAt` | section `onSaved(result)` |
| No dirty section | no request | none |

## Access contract

`ProductDetailsScope.fromAccess` derives `canManage` from the existing server-backed `AccessCubit` permission snapshot using `catalog.manage`; it does not create `catalog.view`. An authenticated user without that permission receives `readOnly=true`. The backend remains the security boundary; hiding write controls is not authorization.

## Location contract

`ProductDetailsLocation.fromUri` accepts tabs `basic, colors, sizes, variants, details, review` and sections `barcodes, images, descriptive, attributes`. A valid section forces `tab=details`; an invalid tab falls back to `basic`; an invalid section is ignored. `copyWith` and `toQuery()` support round-tripping.

## Scope exclusions and verification

- CAT-01 list, repository, routes, and existing `SaveProductDefinitionUseCase` are reused; do not rebuild them.
- No new RPC, product-definition repository/command/result, generated code, package, or Supabase migration is introduced by this contract. The Storage cleanup adapter uses the existing `IApiClient.delete` endpoint.
- SQL tests for B-57/B-60 are not REST/JWT or Storage API acceptance tests.
- Flutter format/analyze/test are verified only by the GitHub Actions run linked from the P1 PR.


## Page-scoped event and preview lifecycle

`ProductDetailsEvents`, `ProductPreviewHub`, and `ProductDraftCoordinatorCubit` are required to be runtime objects owned by one product-details page instance: create them for that page, close them from its owning State's `dispose`, and never register them as GetIt singletons or share them across product pages. Their current P1 implementations support close/dispose; the P1 `ProductDetailsPage` is still an honest placeholder, so the page-level creation/disposal wiring is a shell/orchestrator implementation responsibility, not a claim that the placeholder page already instantiates them. `ProductDetailsEvents.publish` and `ProductPreviewHub.publish` ignore calls after close and do not throw.

## Details-tab ordering and block placement

- For `tab=details` with no `section` query parameter, P3A renders blocks in visual-stage order, not by the raw `ProductBlockSpec.order` value. This ordering is applied by P3A; it is not implemented by P1's generic registry ordering.
- Block `01.6` (`AdvancedSettingsBlock`) is registered at `tab=details`, `section=attributes`, with `stageGroup=advanced`. It remains part of the advanced navigation group even though it is owned by the `basic` folder.

## B-57 `applied` response semantics

- `docs/implementation/CAT-02_DEV03_client_integration.md` states that B-57 `applied` includes every supplied section. `docs/backend/DATA_MODEL.md` records the applied migration `b57_include_all_sections_in_applied_response` alongside the B-57 migration set. Therefore, under the documented backend contract, every submitted top-level key should be present in `applied`.
- P1 keeps the existing `applySaved` behavior: `appliedSections` is used as the confirmation/information list, and a section receives `onSaved` only when at least one of its submitted keys appears there. The added negative test documents fail-safe handling of a contract-violating response: an omitted key does not clear dirty state; the section remains eligible for a subsequent save/reconciliation. Such an omission is a backend response-contract violation, not an expected no-op response.
- The backend contract evidence is documentation/migration inventory and SQL-test status reporting; it does not establish REST/JWT behavior.

## Product route access

- `/catalog/products/new` is a write/create route and requires the server-backed `Permission('catalog.manage')`; missing, failed, or unavailable permission snapshots are denied to `AccessRoutes.denied.path`.
- `/catalog/products/:id` remains readable by any authenticated user with a successfully loaded access snapshot. Write controls inside the page continue to derive from `catalog.manage`.

## R10 progress-step and preview-slice contract

The `StepStatusSlice.step` value is the R10 progress index, not the visual-stage number shown in the UI Build Spec or in the prompt schedule. The only valid progress indices are 1–8:

| R10 step | Progress meaning | Prompt owner(s) | Preview input(s) |
|---:|---|---|---|
| 1 | Basic identity | P4 | `IdentityPreviewSlice` |
| 2 | Catalog placement and product type | P4 | `IdentityPreviewSlice` |
| 3 | Colors | P5 | `ColorsPreviewSlice` |
| 4 | Sizes | P6 | `SizesPreviewSlice` |
| 5 | Variants | P7 | `VariantsPreviewSlice` (P7 row shape is defined in the P7 section below) |
| 6 | Barcodes and SKU | P8 | `BarcodesPreviewSlice` (shape to be defined by P8 before implementation) |
| 7 | Images, descriptive classification/materials, and attributes | P9, P10, P11 | Owner-specific preview slices; P12 aggregates the three sources |
| 8 | Review | P12 | Read-only aggregation of the loaded sections and step statuses |

The following payload keys are established by P4–P6 and are stable inputs for later prompts. Owners must publish these exact keys and types; consumers must not rename, reinterpret, or duplicate them.

### `IdentityPreviewSlice` — P4 owner

A `Map<String, Object?>` with these keys:

| Key | Type | Meaning |
|---|---|---|
| `name` | `String` | Product name |
| `model_code` | `String` | Model code, kept LTR |
| `description` | `String` | Product description |
| `product_type_id` | `int?` | Selected product type |
| `product_type_name` | `String?` | Display name of the selected type |
| `brand_name` | `String?` | Display name of the selected brand |
| `gender_ids` | `List<int>` | Selected gender IDs |
| `category_ids` | `List<int>` | Selected category IDs |
| `primary_category_id` | `int?` | Selected primary category |

The map may omit a nullable key only if the producer's documented state has no value for it; list keys are always present, including as empty lists. `name`, `model_code`, and `description` are non-null strings (empty string is allowed while editing).

### `ColorsPreviewSlice` — P5 owner

A list of maps. Every color item has:

| Key | Type | Meaning |
|---|---|---|
| `key` | `String` | Stable identity: `id:<n>` for persisted colors or `temp:<temp_id>` for new colors |
| `id` | `int?` | Persisted product-color ID |
| `temp_id` | `String?` | Temporary ID for a not-yet-persisted color |
| `name` | `String` | Product color name |
| `is_composite` | `bool` | Whether the product color is composite |
| `parts` | `List<Map<String, Object?>>` | Parts and their components |

Each `parts` item contains `part_name: String?` and `components: List<Map<String, Object?>>`. Each component contains `color_id: int`, `color_name: String`, `hex: String?`, `percentage: int`, and `is_primary: bool`. `color_id` is the reference color ID, not `product_color_id`.

### `SizesPreviewSlice` — P6 owner

A list of maps. Every selected size item has:

| Key | Type | Meaning |
|---|---|---|
| `size_id` | `int` | Selected size ID |
| `name` | `String` | Size display name, kept LTR |
| `code` | `String?` | Optional size code |
| `group_id` | `int` | Central size-group ID |
| `group_name` | `String` | Size-group display name |
| `sort_order` | `int?` | Stable display order |

### Future-prompt consumption rules

- P7 consumes `IdentityPreviewSlice`, `ColorsPreviewSlice`, and `SizesPreviewSlice` when deriving variant options; it owns and defines `VariantsPreviewSlice` before P8/P12/P13/P14 consume it.
- P8 owns and defines `BarcodesPreviewSlice`; P12/P13 consume it without changing its meaning.
- P9, P10, and P11 each own their own preview payload contract for descriptive/materials, attributes, and images respectively. All three contribute to R10 step 7; none may assign 6, 7, or 9 based on a visual-stage number.
- P12 consumes the established P4–P11 preview contracts, aggregates review/readiness, and owns R10 step 8. P13 is read-only and consumes the same published slices/statuses; it does not redefine them.
- P14 is a cross-step color × size matrix, not a ninth R10 step. It consumes the P5 color and P6 size contracts, plus P7 variants, and must not change their payload keys or publish a conflicting step index.

### Resolved contract gap — aggregation of R10 step 7

Resolved in P7 by adding optional `StepStatusSlice.source` to the shared contract. Existing publishers remain source-compatible when they omit it; P9, P10, and P11 must publish stable `source` values (`p9`, `p10`, `p11`) so P12 can aggregate step 7 by owner rather than event order. P7 publishes step 5 with `source: p7`. The existing step, completion, and missing-count meanings are unchanged.


## P4 — identity preview and R10 steps 1–2

P4 owns the immutable IdentityPreviewSlice map. Publish it from current section state (not from a network request) whenever the header or categories section changes. The exact keys and types are:

| Key | Type |
|---|---|
| `name` | `String` |
| `model_code` | `String` |
| `description` | `String` |
| `product_type_id` | `int?` |
| `product_type_name` | `String?` |
| `brand_name` | `String?` |
| `gender_ids` | `List<int>` |
| `category_ids` | `List<int>` |
| `primary_category_id` | `int?` |

The three text values are always present, including as empty strings during editing. The two ID lists are always present, including as empty lists. Nullable values may be null when not selected.

One P4-owned aggregator publishes StepStatusSlice for R10 step **1** (basic identity; complete when `name` exists) and step **2** (catalog placement and product type; complete when `product_type_id` exists). `missingCount` counts only these confirmed NOT NULL requirements: missing name for step 1 and missing product type for step 2. Categories and genders are optional and do not increase missingCount. Do not use visual-stage numbers as progress indices.

Block ownership and mapping: 01.1 and 01.6 both use the same page-scoped `ProductHeaderSection` registered under `header`; 01.2 uses `ProductCategoriesSection` registered under `categories` and emits both top-level B-57 keys `categories` and `genders`. The shared loader is page-scoped and supplies both sections from one initial GET. Every preview publication is null-safe through `scope.previewHub?.publish(...)`.

## P5 — ColorsPreviewSlice (R10 step 3)

```text
ColorsPreviewSlice.values[]:
  key: String        // "id:<id>" for persisted colors; "temp:<temp_id>" otherwise
  id: int?
  temp_id: String?
  name: String
  is_composite: bool
  parts[]:
    part_name: String?
    components[]:
      color_id: int   // public.colors reference ID, never product_color_id
      color_name: String
      hex: String?
      percentage: int // integer percentage, 1..100; each part totals exactly 100
      is_primary: bool
```

P5 publishes this immutable slice after every color-state change and after ID mapping in onSaved. A simple color is one unnamed whole-item part with one 100% reference component. Composite colors may describe the whole item or independently named parts; each part is validated and sent as one complete component set. The preview must show the product-color name and component percentages; it must not derive an averaged HEX value. R10 status is StepStatusSlice(3, colors.isNotEmpty, 0); colors are optional for saving, and the step's completion indicator follows the agreed non-empty display rule.

The VariantsPreviewSlice subscription is a read-only safety signal for removal controls. P5 consumes `product_color_id: int?` and `product_color_temp_id: String?` from each variant map, matching the B-57 variant payload names; P7 must publish these keys without renaming them. Persisted variant usage is also queried from product_variants.product_color_id; either source is sufficient to disable removal. The backend FK remains the final race-safe guard. Existing inactive reference-color links remain unchanged and visible as inactive; only active references can be newly selected.


**P5 integration note:** the existing `catalog_details_boundaries_test` rejects imports from sibling `details/pickers` owners. P5 therefore uses the Core `SearchableDropdown` with active `CatalogLookup` options and a colors-owned `ProductColorQuickAddCoordinator` adapter over `QuickCreateLauncher` (including the `/catalog/colors` owner-route fallback). This preserves the permission/refresh/returned-ID behavior without crossing the detail-owner boundary. Direct reuse of P2's picker/coordinator remains blocked until that API is promoted into `details/shared`.

Component `sort_order` is assigned monotonically across all parts of a product color, not reset for each part, so nested reads and full-section saves retain deterministic component order.

## P6 — live identity, size suggestions, and preview integration

- The P1 `ProductPreviewHub` remains a broadcast-only contract. The page runtime owns a `ProductPreviewSnapshotStore` adapter that subscribes before any block opens, retains the latest immutable slice by concrete type, and forwards later slices. Lazy sections use `latest<IdentityPreviewSlice>()` and `latest<VariantsPreviewSlice>()` without changing the frozen P1 contract.
- P6 loads the persisted product identity and size data itself. If a latest `IdentityPreviewSlice` exists, its `product_type_id` and `gender_ids` override the persisted identity for suggestion calculation. When an unsaved product-type change arrives after P6 is open, P6 re-queries `product_type_size_groups` for that type; a request sequence guard prevents an older response from replacing a newer identity.
- A gender-only change recalculates suggestions from the currently loaded type links. The pure resolver retains its exact-gender-then-general fallback and stable `sort_order` ordering.
- UI-02 is a proposal only. It appears only after the identity basis changes while at least one size is already selected and there are missing suggested groups or sizes. Existing selections remain unchanged. The user may check proposed groups and individual sizes, then explicitly apply the selected additions; dismissal or navigation does not mutate the product draft. No size is copied, removed, or replaced automatically.
- `VariantsPreviewSlice` is read as an additional removal guard. The protected size IDs are the union of persisted variant usage and the latest variants preview. A protected group/size control is disabled with a visible localized reason.
- P6 publishes `SizesPreviewSlice` with the exact `size_id`, `name`, `code`, `group_id`, `group_name`, and `sort_order` keys, and publishes `StepStatusSlice(4, selectedSizeIds.isNotEmpty, 0)` after load and every selection mutation.
- Central size management already has the typed `CatalogSizeManagementSession` / `CatalogSizeManagementResult` contract. When that session is present, the CAT-07 systems → groups → sizes transitions use `push` so the product-details route remains mounted underneath and its dirty section state is retained. Ordinary CAT-07 navigation without a session continues to use `go`. The created group/size ID is returned through the session; P6 refreshes central options and selects only that created item.


## P7 — VariantsPreviewSlice and B-57 variants section

VariantsPreviewSlice.values[] is an immutable list of immutable row maps. Each row uses these exact keys:

| Key | Type | Meaning |
|---|---|---|
| id | int? | Persisted product_variants.id; omitted for a new row |
| temp_id | String? | Stable client ID for a new row; omitted for persisted rows |
| product_color_id | int? | Persisted product-color relation; exact key consumed by P5 |
| product_color_temp_id | String? | New product-color relation; exact key consumed by P5 |
| size_id | int? | Selected central size ID |
| variant_name | String? | User-facing variant name; matches B-57 |
| sku | String | Current SKU value (generated or manually overridden) |
| is_sku_manual | bool | Whether the current SKU is a user override |
| is_active | bool | Variant lifecycle state |
| is_default | bool | Whether this is the product's default variant |

Rows represent actual persisted variants or explicit user-created rows only. A change to color/size previews updates the available choices; it must not silently create a Cartesian product or invent combinations. New rows are created only after the user explicitly selects the color/size pair. Missing SKU components use the existing generator's stable X token; never derive color codes from a name or ID.

P5 and P6 consume the color identity keys above as a read-only removal-protection signal. P7 publishes this slice after load, every row mutation, and successful B-57 ID mapping.

### P7 B-57 payload

P7 owns the top-level variants section. Each item may contain only the documented B-57 fields: id or temp_id, product_color_id or product_color_temp_id, size_id, unit_id when supplied, sku, variant_name, is_active, is_default, and option_values only if a later approved UI owner supplies them. The client must not send variant_key; the database trigger owns it. B-57 upserts listed rows and does not physically delete omitted rows. Use is_active=false to stop a row.

A row known to have stock movement is protected from changing its identifying color/size/SKU fields or being stopped. If the usage status cannot be established, the editor must fail closed rather than assume the row is unused. The documented backend contract does not yet identify a dedicated, catalog-readable usage endpoint; any missing reliable usage signal is recorded as a backend request rather than bypassed.

### SKU color-code decision

The current P5 publisher includes the reference colors.code as a component-level value in runtime maps, but the approved P5 table above does not guarantee that key. COLORS_GENERATED_CODE_REQUEST.md describes the existing colors.code as client-generated/editable and proposes a future server-generated immutable code; it does not define a composite product-color SKU token. Therefore P7 does not depend on that undocumented field: it uses the existing SKU generator's X token for the color part until a stable component-code and composite aggregation contract is approved. No name/ID-derived token is permitted.

## StepStatusSlice producer identity

StepStatusSlice adds an optional source string. Omitting it remains source-compatible with existing P4–P6 publishers. New publishers must use stable identifiers (p4, p5, p6, p7, p9, p10, p11) so P12 can retain the latest status per producer for step 7 without relying on event order. This does not change step, isComplete, or missingCount semantics.
