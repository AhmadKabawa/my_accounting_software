# P4.2 JSON transfer — stage 4 brief

## Contract
- Export envelope: `formatName=vaude.print-template`, `formatVersion=1`, `codecVersion=2`, `name`, `kind`, and `definition`. The definition contains only the codec payload fields needed to reconstruct the template; identity, database metadata, credentials and absolute URLs are excluded.
- Imports create a new template only. The existing `PrintTemplateCodec` is the sole definition decoder/validator; v1 is decoded by that codec and normalized to v2 on export.
- Reject input over 256 KiB before JSON parsing; cap recursive JSON depth at 12 and visited values at 1,500. Reject unknown envelope fields, unknown codec fields/types, markup/script/URL strings and unsafe image paths.
- Import geometry must be positive, width <= 1,000 mm and physical page height <= 2,000 mm. `PrintTemplateLimits` and `PrintTemplateCodec` enforce these shared bounds; a sheet with omitted explicit height is checked by its resolved grid height. Missing safe asset keys are warnings only; no asset upload is attempted.
- Names are compared case-insensitively. A collision requires a suggested alternative and explicit user confirmation before save.
- Save uses the existing create-new RPC route. A failed save leaves the imported definition available as an unsaved draft.

## Platform boundary
- No file picker/save adapter exists in Core for both Web and Windows. Do not add a package without owner approval. Provide JSON copy/paste as the supported fallback; native file selection/download remains a documented gap.

## Screen design brief
- Existing route: `/settings/printing/templates`; CRUD list remains unchanged. Import preview is an embedded confirmation dialog (utility sub-flow), not a new list engine.
- Permission: `print.templates.manage`; deny unless AccessCubit is ready and grants it.
- Dialog states: paste input, validation error, parsed summary (name/size/count/missing assets), collision suggestion/confirmation, saving, saved, save failure with draft retained.
- Reuse: `PrintTemplateCodec`, `PrintTemplateLimits`, `PrintTemplatesListCubit.saveTemplate`, existing RPC. No parallel validator, DB writes, Storage mutation or new dependency.
- Responsive: dialog constrained by available width, scrollable content, RTL/LTR and theme inherited from app.

## Stage 5 — built-in calibration template
- Add read-only built-in template id `builtin.calibration.print` (100 × 150 mm, label role) to the existing built-in collection; the existing repository marks built-ins read-only and the management flow duplicates them through the normal create-new path.
- Use only existing `PrintStaticTextElement` and `PrintBarcodeElement`: horizontal/vertical 10 mm ruler labels, X/Y zero-offset reference, labelled 50 × 30 and 70 × 50 mm text-box guides, Arabic/RTL and Western-digit samples, and three Code 128 renderings bound to the existing registered `barcode` field at 5/7/9 mm bar heights. They intentionally repeat the selected product barcode; different encoded data lengths are checked by printing products with short and long barcode values.
- The box guides are printed text references, not vector rectangles or certified dimensional standards; actual dimensions, margins and offsets must be measured from paper and recorded in the physical checklist.
- Automated widget test renders the built-in template at 72 DPI and asserts page dimensions, ruler/label content, three barcode elements and no blocking renderer issue. A feature-level integration test composes the template through `ProductPrintFields.registry` and `PrintComposer`, confirming all three barcode elements receive the registered barcode value before rendering. These are software/render regressions only, not a physical print or scan result.
- No screen, route, asset, Storage operation, database change or dependency is added. Existing template management permission and duplicate flow remain authoritative.
