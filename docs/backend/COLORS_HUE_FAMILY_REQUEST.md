# Backend request: color hue/family filter and sorting

Status: request only; no migration/RPC applied. See also [generated immutable color code request](COLORS_GENERATED_CODE_REQUEST.md). The list is paginated server-side (`getPaginated(page, limit)`), so local page filtering/sorting would be misleading.

Propose generated or indexed computed columns `hue`, `saturation`, `lightness`, and `color_family`, normalized from 3/6/8-digit HEX by an SQL function. Null HEX should sort last and classify as unspecified. Filter contract: `color_family=eq.<family>`; hue sorting should preserve multi-sort priorities and directions and define relative-luminance light-to-dark ordering. Add appropriate indexes and preserve exact filtered counts. HSL is selected for compatibility with current SQL and helper; OKLCH is a future refinement. Dart pure helper/tests are supplied but capability remains disabled pending server support.
