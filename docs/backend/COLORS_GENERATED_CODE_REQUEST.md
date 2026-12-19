# Backend request: generated immutable color codes

Status: proposal for backend implementation; **no Supabase schema, trigger, RPC or data was changed by this branch**.

## Existing implementation confirmed in source

- The persisted table field is `colors.code` (required, unique, max 50); it is not `hex_code`.
- `hex_code` is currently nullable and accepts RGB/RGBA HEX.
- `ColorNameAutofill` currently generates `ABC-NNN`: first three letters of the nearest localized color-name enum plus the sum of RGB channels. The UI then allows the user to edit both the name and code.
- This current algorithm is not injective: many distinct HEX values can share the same RGB-channel sum and nearest-name prefix. It therefore cannot prevent duplicates that represent different colors, nor can it make a code reliably identify the HEX.
- `colors.code` already has a UNIQUE constraint, while there is no canonical HEX uniqueness guarantee documented in the current model.

## Read-only live Supabase audit

The connected active project was inspected without changing schema or data:

- `public.colors.code`: `varchar(50) NOT NULL`, unique constraint/index `colors_code_key`.
- `public.colors.hex_code`: nullable `varchar(9)`; check constraint accepts `#RRGGBB` or `#RRGGBBAA`. There is no canonical HEX unique constraint/index.
- `public.colors.name`: `varchar(100) NOT NULL`.
- The only non-internal trigger on `public.colors` is `trg_set_updated_at`; no server-side code generator exists.
- A read-only snapshot returned 3 color rows, all with HEX, 3 distinct canonical HEX values, and no duplicate canonical HEX. This does not replace a database uniqueness constraint or protect against concurrent inserts.
- The client currently computes `ABC-NNN` from the nearest localized name prefix and the sum of RGB channels in `ColorNameAutofill`. `ColorIdentitySection` renders the code as an editable `AppTextField`, and `ColorsRemoteDataSourceImpl._draftJson` sends `code` on both create and update.

The live evidence confirms that making the code read-only or omitting it from the client payload before a backend trigger is deployed would break the current required-column contract. No DB changes were made.

## Recommended contract

Make `code` server-generated and immutable to the client. Keep `name` user-editable. The code should be deterministic from canonical HEX and its hue family:

| HEX | Family | Generated code |
|---|---|---|
| `#FF0000` | red | `RED-FF0000` |
| `#00BFFF` | cyan | `CYN-00BFFF` |
| `#663300` | brown | `BRN-663300` |
| `#FF000080` | red | `RED-FF000080` |

Canonicalization rules:
1. Remove optional leading `#`, uppercase, expand 3-digit shorthand to 6 digits.
2. Treat `#RRGGBBFF` as the same opaque color as `#RRGGBB`; preserve non-opaque alpha as 8 digits.
3. Derive the family from the same documented HSL hue bands used by the Dart helper.
4. Use the full canonical HEX in the suffix. The family prefix is for readability/grouping; the full suffix prevents the current RGB-sum collision.
5. For legacy or new rows with null HEX, generate a stable fallback such as `CLR-<zero-padded id>`. Do not invent a fake HEX and do not make the optional HEX mandatory solely to obtain a code.

## Required database behavior

1. Audit and report existing duplicate canonical HEX values before enforcing uniqueness. Normalize equivalent shorthand/case/opaque-alpha forms as one color.
2. Backfill `code` from canonical HEX for existing rows with HEX. For rows without HEX, use the ID-based fallback. Check generated-code collisions before applying.
3. Add an immutable SQL normalization/family function (or equivalent generated expression) and a canonical `hex_key` generated column for non-null HEX. Add a partial UNIQUE index on `hex_key` so duplicate colors are rejected even if a client bypasses code generation.
4. Add a BEFORE INSERT OR UPDATE OF `hex_code` trigger that always sets `code` from canonical HEX/family, or the ID fallback when HEX is null. Ignore client-supplied `code`; do not regenerate it when only `name` changes.
5. Preserve `code` NOT NULL + UNIQUE. Return SQLSTATE `23505` for duplicate canonical HEX/code and map it to the existing duplicate-color form error.
6. Ensure the trigger handles an INSERT's identity value before NOT NULL/UNIQUE constraints are checked; verify this with an actual migration test.

## Client contract after backend deployment

- The editor exposes only the color name as editable identity text. The code becomes a read-only generated preview when HEX exists; with no HEX, show a localized “generated after save” hint until the server returns the ID-based code.
- Stop sending user-controlled `code` on updates. On create, send the HEX and name; backend trigger owns `code`.
- Keep searching server-side by `name`, `code`, and `hex_code`.
- Keep code sort available as a stable identifier sort. For meaningful visual ordering, sort by `color_family`, then hue, then relative luminance (light-to-dark), with null HEX last. Keep all sorting/filtering on the server because the list is paginated.
- Add server-side filter for family and hue range. Preserve ordered multi-sort priorities and directions (P-18); do not sort only the current page.

## Why not use only the name or RGB sum?

The nearest color name is a suggestion, not identity: two distinct HEX values can resolve to the same name. The RGB sum is many-to-one. A complete canonical HEX suffix is deterministic and collision-free for distinct canonical HEX strings; the database unique index remains the final race-safe guarantee.

## Current branch implementation

- Added a pure Dart preview helper and tests for family-prefixed canonical codes.
- It is intentionally not wired into the create/update API or made read-only in the editor yet: that would be unsafe before the server trigger/fallback is deployed, because the current backend expects a client-provided required `code`.
