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
PR: [#271 — merged](https://github.com/AhmadKabawa/my_accounting_software/pull/271)
Merge commit: `54e0914ae95545fa14e050b6e7fd9040db6088cb`
Current review baseline: `main` at `16a0a48a0b61e8b98c180183a80116682ed11ace`

## Guardrails
- No migrations, DML, direct table writes, schema changes or Storage policy changes were part of P4.2.
- Template reads use the existing remote repository; writes use `save_print_template` RPC only.
- No asset upload, overwrite, delete, listing or cleanup. The editor selects safe keys already referenced by loaded templates.
- Built-ins remain read-only; duplicate creates a custom draft. ERP31/ERP32 and remote-read failures retain the draft.
- JSON transfer is clipboard-based; no native file picker/download dependency was added.

## Phase status

| Phase | State | Evidence / remaining |
|---|---|---|
| 0 — P4.1/B-76 documentation | Complete | Earlier CI checkpoints are recorded in the PR history. B-76 remains a backend/asset-management follow-up. |
| 3 — Visual template editor | Implemented and merged | Responsive editor, shared renderer preview, bounded undo/redo, dirty guard, asset validation and RPC save path. Nested non-field children inside two-column rows still require remove/recreate rather than inline editing. |
| 4 — JSON import/export | Implemented and merged | Strict bounded envelope, codec validation/migration, unsafe-value rejection, duplicate-name confirmation and clipboard fallback. |
| 5 — Calibration template | Implemented and merged | Read-only built-in `builtin.calibration.print` and automated renderer/composer coverage. Physical measurements and barcode scans remain unverified. |

## CI evidence
- P4.2 final head: `2b7417a9250e5b25de3b72ed17ad78f53e5e3f3e`.
- [P4.2 Push CI run 50692836561](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50692836561): success. Analyze, all five test shards and CI gate passed; targeted test job was skipped by workflow conditions.
- Current `main` head: `16a0a48a0b61e8b98c180183a80116682ed11ace`.
- [main Flutter CI run 50878059938](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/50878059938): success.
- Local Flutter/Dart execution is not claimed.

## Physical and visual acceptance still open
- No real browser screenshot/pixel review is recorded for the editor.
- No physical printer output, media measurement, calibration-offset measurement or barcode scan is claimed.
- Use [PRINT_PHYSICAL_CHECKLIST.md](../testing/PRINT_PHYSICAL_CHECKLIST.md) to record device, connection, DPI, media, measurements, scan results and commit.
- The calibration guide marks are text references, not certified vector-size rectangles; measure the printed output.
