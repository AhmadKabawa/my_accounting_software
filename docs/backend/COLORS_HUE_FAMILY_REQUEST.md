# Backend request: color hue/family filtering and sorting

**Status:** [Migration 113](applied_migrations/2026-12-29/migrations/113_color_identity_hue.sql) is registered on the approved test project as `20261229165524`. The color identity trigger and `public.colors_with_hue` are present. Flutter capability activation, end-to-end access checks, and production status require separate verification.

The Colors repository calls `getPaginated(page, limit)`; filtering or sorting only the current page would return incomplete and misleading results. The Dart HSL helper is a reference implementation, not a client-side list operation.

## Read-only schema audit

The connected active Supabase project was inspected with read-only catalog queries:

- `public.colors` currently has `id`, `name`, `code`, nullable `hex_code`, `is_active`, `sort_order`, `created_at`, `updated_at`, `uuid`, and `origin_node_id`.
- `code` is NOT NULL and has the unique constraint `colors_code_key`.
- `hex_code` is nullable and has a format check for `#RRGGBB` or `#RRGGBBAA`; there is no unique constraint/index on canonical HEX.
- The only non-internal trigger on `colors` is `trg_set_updated_at`; no code-generation or hue-family trigger exists.
- No `hue`, `saturation`, `lightness`, `color_family`, or relative-luminance column currently exists.
- A read-only aggregate found 3 color rows, 3 distinct canonical HEX values, and no duplicate canonical HEX in the current data snapshot. This is only a snapshot; the database must enforce uniqueness to prevent concurrent duplicates.

The repository's `docs/architecture/DATA_MODEL.md` path was not present on `vscode` or either source branch. The live schema above and the existing migrations must therefore be treated as the current database evidence until the canonical data-model document is restored or its correct path is identified.

## Required normalized color model

Add immutable SQL functions (or equivalent immutable generated expressions) that:

1. Accept nullable HEX and trim whitespace.
2. Accept an optional leading `#`; normalize to uppercase.
3. Expand 3-digit shorthand to 6 digits, accept 6-digit RGB and 8-digit RGBA.
4. Treat opaque `RRGGBBFF` as the same RGB color as `RRGGBB`; preserve non-opaque alpha in the canonical identity key.
5. Return NULL-derived numeric attributes for missing/invalid HEX without inventing a color.
6. Use the same HSL classification bands as `lib/app/features/catalog/colors/domain/color_hue.dart`.

Recommended generated/indexed attributes:

| Attribute | Purpose |
|---|---|
| `hex_key` | Canonical uppercase HEX identity, with opaque alpha collapsed |
| `hue` | Hue in degrees, normalized to [0, 360) |
| `saturation` | HSL saturation in [0, 1] |
| `lightness` | HSL lightness in [0, 1] |
| `color_family` | Stable family key |
| `color_family_order` | Numeric order for the documented family sequence; do not rely on alphabetical text ordering |
| `relative_luminance` | WCAG relative luminance in [0, 1], used as a light-to-dark tie-breaker |

The SQL family classification must match these half-open hue bands:

| Family | Hue |
|---|---:|
| red | 345–360 and 0–15 |
| orange | 15–40 |
| yellow | 40–65 |
| green | 65–165 |
| turquoise | 165–190 |
| cyan | 190–210 |
| blue | 210–255 |
| violet | 255–290 |
| pink_purple | 290–345 |

Neutral classification takes precedence when saturation is below 0.10, lightness is below 0.08, or lightness is above 0.95. Classify those as gray, black, or white according to lightness. Classify low-lightness red/orange colors as brown using the same documented threshold as the Dart helper. Missing HEX is `unspecified` and must sort last.

HSL is selected for compatibility with the existing SQL/Dart contract. OKLCH may be evaluated later as a separate, versioned refinement; do not silently change classification semantics.

## SQL functions and indexes

Provide and test immutable, deterministic functions equivalent to:

- `erp.normalize_color_hex(text) -> text`
- `erp.color_hex_to_hsl(text) -> (hue, saturation, lightness)`
- `erp.color_family_from_hex(text) -> text`
- `erp.color_relative_luminance(text) -> numeric`

Use a generated canonical `hex_key` (or an equivalent stored generated value) and a partial UNIQUE index for non-null HEX. This must reject equivalent casing, optional hash, shorthand, and opaque-alpha representations after canonicalization. Audit and resolve duplicates before applying the unique index. Keep existing `code` NOT NULL + UNIQUE intact.

Add indexes appropriate to the actual query plan, including a partial composite index for non-null colors ordered by `color_family_order`, `hue`, `relative_luminance`, and stable `id`; add a family lookup index where the planner benefits. Validate with `EXPLAIN (ANALYZE, BUFFERS)` against representative data rather than adding speculative indexes.

Functions must not bypass RLS. Prefer immutable invoker-safe functions; do not introduce SECURITY DEFINER merely to make the list query work.

## Query contract

Keep filtering and ordering server-side, and preserve exact filtered counts used by the pagination UI.

Suggested query parameters:

- Family: `color_family=eq.<family>` or `color_family=in.(red,blue,...)`.
- Hue range: `hue=gte.<min>` and `hue=lt.<max>`; red's wraparound range must be represented as two ranges or a family filter.
- Search continues across `name`, `code`, and `hex_code`.
- The `unspecified` family must be selectable if the product requires filtering records without HEX.

The Flutter query builder expands the Hue criterion in-place into PostgREST order terms:

1. `color_family_order.{asc|desc}.nullslast` in the selected direction,
2. `hue.{asc|desc}.nullslast` in the selected direction,
3. `relative_luminance.desc.nullslast` within the same family/hue (light to dark),
4. `id.asc.nullslast` as a stable final tie-breaker.

Backend must expose these generated columns and accept their order terms. The proposed `color_family_order` sequence follows the hue bands, inserts brown after orange, places neutral families after chromatic families, and puts unspecified last; confirm the final neutral ordering with the product owner before migration.

When Hue is one criterion among multiple user criteria, the client preserves its exact priority position and direction relative to every other criterion. Do not append hidden `sort_order` or overwrite user priorities. Keep P-18 semantics: all selected criteria, independent directions, unique fields, and deterministic order. A descending Hue criterion reverses family and hue order, while relative luminance remains descending inside each family/hue so colors stay light-to-dark.

All nullable derived fields must use NULLS LAST in both directions. Records without HEX remain at the end of the result set and in the `unspecified` family.

## Response contract

The list response may include the derived attributes so the UI can render/filter the server-returned values without recomputing identity:

```json
{
  "id": 123,
  "name": "Blue",
  "code": "BLU-0000FF",
  "hex_code": "#0000FF",
  "hue": 240.0,
  "saturation": 1.0,
  "lightness": 0.5,
  "color_family": "blue",
  "color_family_order": 6,
  "relative_luminance": 0.0722
}
```

The values above are an illustrative response shape, not a proposed code-generation format. Keep the existing response fields backward-compatible and include exact count metadata required by `PaginatedParserPresets.supabase`.

## Acceptance tests required on the backend

- HEX normalization for `#RRGGBB`, `RRGGBB`, `#RGB`, lowercase, 8-digit alpha, and opaque alpha.
- Exact Hue boundary behavior for every family, including red wraparound.
- Neutral thresholds at saturation 0.10 and lightness 0.08 / 0.95.
- Brown classification and missing/invalid HEX behavior.
- Relative luminance values for black, white, and primary RGB colors.
- Duplicate canonical HEX rejection, including concurrent inserts and equivalent representations.
- Multi-sort priority/direction preservation with Hue in first, middle, and last positions.
- NULLS LAST in ascending and descending sorts; stable pagination across equal values.
- Family/hue filters with correct total counts and RLS visibility.
- Query-plan evidence for the selected indexes.

## Client gate

The Flutter code exposes a `ColorsCapabilities.serverHue` constant and conditionally includes the Hue option only when it is true. Keep it false until the deployed backend implements and verifies the complete filter/sort contract above. Do not enable local filtering/sorting on a fetched page.
