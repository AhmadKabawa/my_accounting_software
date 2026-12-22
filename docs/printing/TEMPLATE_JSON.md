# Portable print template JSON

The transfer file uses a `formatName` of `vaude.print-template`, `formatVersion` 1 and a separate `codecVersion`. The top-level `name` and `kind` supply the identity shown to the user. Import creates a new template with a generated ID. The file limit is 256 KiB.

The `definition` object accepts the printer role, millimetre dimensions, margins, elements, optional sheet geometry and an optional relative background asset key. It carries no database identity or audit metadata. The decoder rejects unknown keys and validates supported element types and bounds. Imported references do not upload images.

```json
{
  "formatName": "vaude.print-template",
  "formatVersion": 1,
  "codecVersion": 2,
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
