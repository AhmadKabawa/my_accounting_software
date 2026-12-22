# Portable print template JSON

The transfer file uses a `formatName` of `vaude.print-template`, `formatVersion` 1 and a separate `codecVersion`. The top-level `name` and `kind` supply the identity shown to the user. Import creates a new template with a generated ID. The file limit is 256 KiB.

The `definition` object accepts the printer role, millimetre dimensions, margins, elements, optional sheet geometry and an optional relative background asset key. It carries no database identity or audit metadata. The decoder rejects unknown keys and validates supported element types and bounds. Imported references do not upload images.

Codec 3 adds `image.source`, `divider`, and `section`. Codec 1 and 2 still decode. An image from codec 2 is read as `source: "asset"`. Saving or exporting writes `codecVersion: 3` and keeps database `schema_version` at 1.

- An asset image uses `source: "asset"` and a relative `assetPath` in `print-assets`. A brand logo uses `source: "brandLogo"` and omits `assetPath`. Both accept `heightMm`, optional `widthMm`, and `fit`.
- A divider uses `type: "divider"` and optional positive `thicknessMm` (default 0.3). A section uses `type: "section"`, a plain-text `title`, and a `children` array of template elements. Existing size, depth, and element-count limits apply.
- Uploads accept verified PNG, JPEG and WebP under the print image limits. Brand logos come from the configured Supabase project, under `product-images/brands/`. An unavailable logo produces a warning and is omitted from the printed output.
- The image loader checks dimensions from PNG, JPEG and WebP headers before decoding assets or brand logos. Upload preparation uses the same header reader and resizes images when they exceed storage limits.

```json
{
  "formatName": "vaude.print-template",
  "formatVersion": 1,
  "codecVersion": 3,
  "name": "Product label",
  "kind": "label",
  "definition": {
    "printerRole": "label",
    "widthMm": 50,
    "heightMm": 30,
    "margins": {"topMm": 1, "rightMm": 1, "bottomMm": 1, "leftMm": 1},
    "elements": [
      {"type": "static", "text": "Product label", "fontSizePt": 10, "alignment": "center", "bold": true}
    ]
  }
}
```
