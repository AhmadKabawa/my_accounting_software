# Quick Create Contract

## Scope and pattern authority

`docs/implementation/QUICK_CREATE_STEP_0_STUDY.md` is the architecture authority. It defines a mixed model: Direct quick-create for simple references, specialized editors for structured entities, derived values for computed fields, and Owner Route for centrally owned workflows. This implementation does not expand the picker UI or duplicate owner CRUD.

## Core contract

- `QuickCreateDraft` carries a name, optional code, and optional shallowly immutable `extras` map.
- `QuickCreateResult` carries persisted ID, display name, optional code, and optional shallowly immutable `extras` map.
- Both maps are copied on construction, exposed through an unmodifiable view, and included in Equatable `props`.
- `QuickCreateSpec` centralizes the key, title/name/code localization keys, and extra-field metadata.
- `QuickCreateResolver.resolve` returns a Failure when a contract is missing.
- `QuickCreateKeys` contains only enabled direct adapters: brand and productType. Owner Route / specialized / derived entities have no key and no adapter.

## Unified picker editor launcher

The `QuickCreateContract` / `QuickCreateResolver` section above documents the separate direct-adapter capability; it is not the picker quick-create entry path.

Picker-originated creation now uses:

`AppEntityPicker → AppEntityQuickAdd → QuickCreateLauncher → AppQuickCreateLauncher → showXEditor`

The application launcher has a default full-editor handler for every `QuickCreateKind`. The lookup-to-launcher mapping is exhaustive in `QuickAddCoordinator.quickCreateKindFor`. These handlers do not imply that every field must display the plus action: the owning feature still controls visibility through its manage permission, editable state, and `canQuickAdd`.

All handlers open the feature's full editor. The editor returns the saved integer ID through `CrudEditorSuccess(id)`; cancellation returns `null`. No generic name/code dialog is used as a fallback. The picker hydrates the saved record by ID and fails closed if it cannot resolve it. See [ADR-quick-create-unified](../adr/ADR-quick-create-unified.md).

## Dialog limitation

`AppQuickCreateDialog` currently collects **name and code only**. The `extras` contract is ready for future use, but the dialog has no extra-field controls and does not collect or persist extras. No picker or product UI was changed in this task.

## Product-detail lookup inventory and entity decisions

This is the consolidated inventory of reference-entity fields across product details and the basic wizard. It records the owning feature, lookup contract, paging/selection behavior where verified, minimum data needed by the owner to create a valid record, and the approved quick-create pattern. It is not permission to add a generic adapter.

| Product field / entity | Owning feature | `CatalogLookupKind` / lookup | Server-paged | Selection | Minimum owner create data / constraint | Decision |
|---|---|---|---|---|---|---|
| Brand | `catalog/brands` | `brands` | Yes | Single | Name + optional slug/code | **A — Direct Quick Create**, enabled |
| Product type | `catalog/product_types` | `productTypes` | No | Single | Name + valid code (fallback slug generated) | **A — Direct Quick Create**, enabled |
| Origin country | `catalog/countries` | `countries` | No | Single | Canonical country name + ISO code | **ج — central geographic reference** |
| Categories | `catalog/categories` | `categories` | Yes | Multiple | Name + optional parent ID + hierarchy path and cycle prevention | **ج — tree / Owner Route** |
| Genders | `catalog/genders` | `genders` | No | Multiple | Approved canonical value and translations | **ج — temporary**, until canonical values are approved |
| Colors / color composition | `catalog/colors` and `products/details/colors` | `colors` | No | Multiple colors; composition is structured | Base color requires HEX + family/classification; composition requires color ID, part name, percentage and total 100% | **ج — specialized editor** |
| Size systems, groups and sizes | `catalog/size_systems`, `size_groups`, `sizes` | Size lookups | Depends on lookup | Groups then multiple sizes | System + group + applicable gender/product type; each size belongs to a group | **ج — Owner Route** |
| Attributes / product attribute values | `catalog/attributes`, `products/details/attributes` | Attribute lookup | Depends on lookup | Multiple attributes; typed value per attribute | Attribute name/code + data type + options for enumerated types; value must match declared type | **ج — specialized typed editor** |
| Option sets / options | `catalog/option_sets` | Option-set lookup | Depends on lookup | Multiple | Option-set definition plus its option records; product value references option ID | **ج — Owner Route** |
| Materials / composition | `catalog/materials`, `products/details/descriptive` | Materials lookup | Depends on lookup | Multiple | Material name/code and classification; product relation requires percentage and valid total | **ج — Owner Route** |
| Fabric types | `catalog/fabric_types`, `products/details/descriptive` | Fabric-type lookup | Depends on lookup | Multiple | Name/code; owner may require further properties or notes | **ج — Owner Route** |
| Care instructions | `catalog/care_instructions`, `products/details/descriptive` | Care-instruction lookup | Depends on lookup | Multiple | Name/code + instruction type/classification, icon and translated labels as defined by owner | **ج — Owner Route** |
| Sports, age groups, seasons, collections, tags | Their respective `catalog/*` features | Feature-owned lookup kinds | Depends on lookup | Multiple | Canonical name and owner-defined code/category constraints | **ج — owner-managed reference values** |

**Approved quick-create decisions**

- **Brand — A:** Direct quick-create is enabled in its owning feature. Name plus optional slug/code is sufficient.
- **Product type — A:** Direct quick-create is enabled in its owning feature. Name and a valid code are required; a valid slug fallback is generated when omitted.
- **Origin country — ج:** keep a central geographic reference and standardized ISO codes; do not create ad hoc countries from the product picker.
- **Categories — ج:** retain the specialized tree workflow; parent selection, hierarchy integrity and cycle prevention are not a flat name/code form.
- **Gender — ج temporarily:** do not create until canonical values, identifiers, translations and ordering are approved.
- **Colors — ج:** a color needs HEX and family/classification; compound color composition needs component references, part names and percentages summing to 100%. To reconsider as **ب**, approve the base-color schema and decide whether composition remains a separate specialized editor.
- **Units — ج:** a valid unit needs a canonical symbol, measurement dimension and conversion/base-unit rules. To reconsider as **ب**, approve conversion semantics, precision and uniqueness constraints first.
- **Materials — ج:** material records need classification and composition/properties beyond name/code. To reconsider as **ب**, define required fields, relations and validation constraints.
- **Care instructions — ج:** records need instruction type/classification, icon and translated labels, not just name/code. To reconsider as **ب**, approve the schema and required localized fields.

No Adapter or `QuickCreateKeys` entry exists for any entity marked ج. Follow `QUICK_CREATE_STEP_0_STUDY.md`: Owner Route for structured/centrally owned data, specialized editor for compound data, and derived values for computed data.

### Basic wizard lookup inventory

| Field | Owner | Lookup kind | Server-paged | Selection | Create data / decision |
|---|---|---|---|---|---|
| Brand | `catalog/brands` | `brands` | Yes | Single | Name + optional slug/code; A |
| Product type | `catalog/product_types` | `productTypes` | No | Single | Name + valid code; A |
| Origin country | `catalog/countries` | `countries` | No | Single | Central geographic reference; ج |
| Categories | `catalog/categories` | `categories` | Yes | Multiple | Parent/child hierarchy; ج |
| Genders | `catalog/genders` | `genders` | No | Multiple | Canonical values not yet approved; ج temporarily |

## Authorization evidence

The repository contains a database-extracted policy snapshot in `docs/backend/DATA_MODEL.md` (header identifies the test project and extraction date 2026-12-02):
- `brands`: RLS is on; read is open; write is `perm[masterdata.manage]` (§8, brands).
- `product_types`: RLS is on; read is open; write is `perm[masterdata.manage]` (§8, product_types).
- §12 describes the standard policy set as separate `p_insert`, `p_update`, and `p_delete` policies, with the permission predicate enforced by database policy expressions. This is server-side RLS evidence, not a UI-only check.

No repository migration file specifically creating these two table policies was found in the tracked SQL files; the evidence here is the extracted `DATA_MODEL.md` snapshot, not a migration source. The pending CAT-02 SQL artifacts are product-save function drafts and do not define these lookup-table policies.

**Permission mismatch to resolve:** `QUICK_CREATE_STEP_0_STUDY.md` describes the UI capability as `catalog.manage`, while the extracted table write policies require `masterdata.manage` for both brands and product_types. A user with only `catalog.manage` may see the quick-add affordance yet be rejected by RLS. This task does not weaken or alter the server policy; align the capability/role assignment or approve a policy change separately. Confirm the live policies and authenticated/anon INSERT behavior in Supabase before release.

## Verification

The branch push workflow owns the formatter auto-fix pass across `lib/` and `test/`; the pull-request workflow verifies formatting without modifying files.

Run formatting, analysis, adapter tests, and the repository CI workflow. No local Flutter SDK is available in the ChatGPT execution environment; results must be read from GitHub Actions and must not be represented as locally run.

## Product type adapter

- Trims and collapses whitespace; rejects an empty name.
- Validates a supplied code against `Slug.isValid` and the 50-character domain limit.
- Makes one bounded server-filtered `getPage` query by name (page 1, 100 rows); it does not scan pages.
- Uses `CatalogNameNormalizer` to compare Arabic-normalized names **only among the rows returned by that server query**.
- Returns an active normalized duplicate instead of creating another row; rejects an inactive duplicate with a dedicated localized failure.
- Creates through the owning `ProductTypesRepository`; create failures pass through unchanged.
- If code is omitted, derives an ASCII slug or generates a valid unique-shaped `product-type-` fallback.

### Search semantics and Arabic normalization limitation

The current server search is literal PostgREST `ilike`, not an Arabic-normalized search:

- `ProductTypesRemoteDataSourceImpl` sends `name.ilike.*term*` OR `code.ilike.*term*`.
- `BrandsRemoteDataSourceImpl` sends `name.ilike.*term*` OR `slug.ilike.*term*` OR `description.ilike.*term*`.
- `ilike` is case-insensitive pattern matching; it does not equate Arabic letter variants such as `أ/ا` or `ة/ه`.
- The adapters then apply `CatalogNameNormalizer` to the returned rows. Consequently, normalized duplicate detection is limited to records returned by the literal search. For example, searching with `افاق` may not return a row stored as `آفاق`, so the client-side normalized comparison cannot detect it.

**Recommended server-side follow-up (not implemented here):** add a persisted normalized-name column maintained on insert/update (with a unique index if the business rule requires global uniqueness), or expose a database function/RPC that applies the same canonical Arabic normalization before matching. The normalization algorithm must be agreed and shared with the client before enforcing uniqueness. The current bounded query also does not scan beyond its page size of 100.

## Authorization evidence

The repository contains a database-extracted policy snapshot in `docs/backend/DATA_MODEL.md` (header identifies the test project and extraction date 2026-12-02):
- `brands`: RLS is on; read is open; write is `perm[masterdata.manage]` (§8, brands).
- `product_types`: RLS is on; read is open; write is `perm[masterdata.manage]` (§8, product_types).
- §12 describes the standard policy set as separate `p_insert`, `p_update`, and `p_delete` policies, with the permission predicate enforced by database policy expressions. This is server-side RLS evidence, not a UI-only check.

No repository migration file specifically creating these two table policies was found in the tracked SQL files; the evidence here is the extracted `DATA_MODEL.md` snapshot, not a migration source. The pending CAT-02 SQL artifacts are product-save function drafts and do not define these lookup-table policies.

**Permission mismatch to resolve:** `QUICK_CREATE_STEP_0_STUDY.md` describes the UI capability as `catalog.manage`, while the extracted table write policies require `masterdata.manage` for both brands and product_types. A user with only `catalog.manage` may see the quick-add affordance yet be rejected by RLS. This task does not weaken or alter the server policy; align the capability/role assignment or approve a policy change separately. Confirm the live policies and authenticated/anon INSERT behavior in Supabase before release.

## Verification

The branch push workflow owns the formatter auto-fix pass across `lib/` and `test/`; the pull-request workflow verifies formatting without modifying files.

Run formatting, analysis, adapter tests, and the repository CI workflow. No local Flutter SDK is available in the ChatGPT execution environment; results must be read from GitHub Actions and must not be represented as locally run.

