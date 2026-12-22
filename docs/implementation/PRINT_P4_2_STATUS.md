# Print P4.2 implementation status

## Local completion branch

`feat/printing-complete` starts from `16a0a48a0`. The previous P4.2 snapshot follows below.

- The serial path now reports an oversized page in preview and blocks dispatch, feeds after every page, exposes the browser port chooser and persists USB identifiers. Settings remain editable with a saved disconnected device and support recovery from malformed JSON.
- The templates list has filters, split creation, JSON import, bulk archive/activation and default selection. The editor uses tabs at narrow widths and offers copy and file export.
- The product print panel removes the repeated table button, keeps print actions in the footer and links missing barcode or price rows to their tabs. The existing pricing view supplies an allowed default list.
- Migrations 28 and 29 are pending local SQL artifacts. This branch has not applied them. The owner deferred CI to merge with main and publication of documentation to acceptance.
- Local verification passed 343 tests covering the print engine, template UI, the price-card button, CRUD, localization and architecture. Dart analysis reported no issues in the changed files. Bash syntax validation passed for the Cloudflare build script.
- The full codec 3 element model, image upload and brand logo, complete per-template options and grouped material persistence remain open. No physical printing or barcode scanning is recorded on this branch.

Branch: feat/print-p4-2-editor-import-export
Draft PR: [#271 → vscode](https://github.com/AhmadKabawa/my_accounting_software/pull/271)
Scope: phase 0 and phase 3 only. No merge to vscode or main.

## Guardrails
- No migrations, DML, direct table writes, schema changes or Storage policy changes.
- Template reads use the existing remote repository; writes use save_print_template RPC only.
- No asset upload, overwrite, delete, listing or cleanup. The editor selects safe keys already referenced by loaded templates.
- Built-ins remain read-only; duplicate creates a custom draft. ERP31/ERP32 and remote-read failures retain the draft/fail closed.
- No JSON import/export or calibration work was started.

## Phase status

| Phase | State | Evidence / remaining |
|---|---|---|
| 0 — P4.1/B-76 documentation | Complete; CI checkpoint passed | [Run 50652534876](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50652534876) and [Run 50652539209](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50652539209), both green on SHA 2a4a69c48166ac78250bfeedf11b29e36aa5acfc. |
| 3 — Visual template editor | Implementation and tests added; final CI pending | Full editor, renderer preview, immutable bounded history, save workflow, referenced-asset validation and responsive test matrix are on this branch. Do not mark closed until Analyze + all five shards + gate are green on one latest SHA. |
| 4 — JSON import/export | Not started | Must wait for phase 3 CI green. |
| 5 — Calibration | Not started | Built-in calibration template and physical checklist work remain. |

## Phase 3 implementation
- Route: /settings/printing/templates/:id; new creates, existing ID edits, duplicate query creates a custom copy.
- Three-panel workspace only when available content width reaches the Core detailContentWidth token; otherwise stacked layout. Uses FormPageTemplate, Core tokens and App widgets.
- Settings: name, kind, printer role, physical dimensions, margins, sheet rows/columns/cell/gaps and optional background asset.
- Structure: add field/static text/barcode/image/two-column row; select, move, duplicate and remove.
- Inspector: field ID/type, caption, font, bold, visibility, alignment, barcode symbology/value/height, image key/size/fit and two-column ratios. Text-field children in two-column rows are editable; nested non-field child elements are identified with a warning and can be removed/recreated, not edited inline.
- Preview: shared PrintComposer + PrintTemplateRenderer; sample data is labelled. Renderer now receives a read-only print-assets resolver with safe-path/byte/image-dimension checks, in-flight coalescing and bounded memory cache.
- Image upload remains visibly disabled. Only safe keys referenced by the loaded remote template set are selectable; before save, each reference must be fetched and decoded successfully. No Storage mutation is exposed.
- Save validates with PrintTemplateCodec.decode(encode(draft)), verifies image assets, then delegates to the existing Cubit/repository RPC path. ERP31/ERP32/network failures retain the draft.
- Dirty navigation guard, save-busy state, retry on read failure, and undo/redo (bounded history) are implemented.

## Tests added
- Editor history, dirty baseline, undo/redo, reorder/duplicate/remove and element limits.
- Product print field IDs and types match the editor field catalog.
- Whole-value numeric input formatters and image-width clearing.
- Widget matrix: 360/600/900/1200 × RTL/LTR × light/dark, plus add/undo/redo interaction.
- Cubit: remote snapshot required, stale-only fail-closed behavior, safe referenced asset-key catalogue.
- Read-only asset resolver: public GET, no auth, cache, unsafe path rejection and invalid image rejection.
- Save validation: image references block save when they cannot be verified.

## Verification and manual acceptance
- Local Flutter/Dart execution is unavailable in this workflow; GitHub Actions is the executable authority. No local analyze/test result is claimed.
- Latest phase 3 CI result: pending until the latest branch SHA is checked.
- Browser screenshots/visual review and real printer output are not claimed. After CI, manually inspect long labels/focus/dirty-back behavior and test the physical printer separately using docs/testing/PRINT_PHYSICAL_CHECKLIST.md.

## P5/P6 review
- M1: 16 widget combinations cover 360/600/900/1200 widths, RTL/LTR and light/dark; assertions require stacked layout below the Core content-width token and wide layout when it fits.
- M2: no real browser screenshot was captured in this workflow; pixel-level visual acceptance remains open.
- M3: no physical printer output was run or claimed; owner acceptance remains in PRINT_PHYSICAL_CHECKLIST.md.
- P6: read-only review against integration/v2-intake-print-picker-combined-2 found 48 changed files, limited to print editor/resolver, Core registration, localization, tests and related documentation. No pubspec, migration, database DML, Storage policy or unrelated feature-module changes.
- Known limitation: two-column row text-field children are editable; nested non-field children show an explicit warning and must be removed/recreated to change their type.
