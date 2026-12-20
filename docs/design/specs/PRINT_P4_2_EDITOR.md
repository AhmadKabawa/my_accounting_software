# PRINT P4.2 — Template editor design brief

## Purpose and route
- Feature: `print_templates`; editor route: `/settings/printing/templates/:id`.
- `:id` is a remote UUID; `new` starts a new template. Existing list create/edit/duplicate actions open this one editor (duplicate starts from a copy, never edits a built-in).
- This is a focused visual document editor, not a CRUD dialog. It needs a full page to keep canvas, element structure and properties visible together.

## Source of truth and access
- Domain: `PrintTemplate`, `PrintTemplateElement`, `PrintTemplateCodec`, `PrintTemplateLimits`.
- Editable elements: field, static text, barcode, image and two-column row, only where supported by the current codec.
- Available dynamic fields come only from `ProductPrintFields.registry`; never invent field IDs.
- Load existing remote rows through `PrintTemplateRepository.getStoredById`. Built-ins are read-only; duplicate creates a new custom draft.
- UI requires `print.templates.manage`; server remains authoritative. Fail closed when access is loading/failed or remote state is unavailable.
- Save only through the existing repository `save` → `save_print_template` RPC. Never write `print_templates` directly. Keep DB `schema_version=1`, codec v2 inside `definition`; preserve remote ID, DB id and expected `updated_at` on edit. ERP31 requires reload; ERP32 is validation feedback.

## Layout and interaction
- Desktop: top command bar (back, name, dirty/saved status, undo, redo, save); left structure panel; centered physical-size canvas preview; right properties inspector.
- Tablet: structure and inspector become switchable side panels around the canvas. Phone: stacked sections with canvas first and collapsible structure/properties; no squeezed three-column layout.
- Canvas preview uses the same `PrintTemplateRenderer` instance and `PrintComposer` as print jobs, with deterministic sample values. It is a design preview, not proof of physical output.
- Structure supports select, add supported element, duplicate, remove and reorder. Properties edit element-specific fields plus template name, kind, role, dimensions, margins and sheet geometry where applicable.
- Undo/redo is bounded and stores immutable template snapshots. Dirty is computed against the normalized initial payload; undoing back to the original becomes clean.
- Dirty back/navigation prompts confirmation; while saving all mutations and navigation are blocked. Save is disabled for invalid or unchanged drafts and repeated submissions are ignored.
- Images may reference existing safe asset keys only. No upload, delete, or Storage access; missing asset preview is visibly unavailable.

## Validation and limits
- Use `PrintTemplateCodec.decode(PrintTemplateCodec.encode(draft))` as the canonical client validation gate.
- Enforce `PrintTemplateLimits`: 80 elements, 500 text chars, 100 name chars, 262144 decode chars, dimensions 1–1000 mm, font 1–200 pt, image path 256 chars.
- Reject invalid sheet geometry and invalid element nesting through codec validation; never silently truncate a valid user's content.
- RPC response is re-decoded before treating save as successful. On ERP31 keep the draft intact and require reload/merge decision; no silent overwrite.

## Core reuse and exclusions
- Reuse `AppPageTemplate` / `AppPageBody`, `AppCard`, `AppButton`, `AppText`, `AppTextField`, app icon and spacing/theme tokens; use existing route guard and `UnsavedChangesGuard` where its contract fits.
- No new dependency, migration, DB/Storage change, new RPC, direct table write, or parallel renderer/codec.
- Keep file responsibilities split below the repository's 300-line presentation and 150-line new-document limits.

## Acceptance and verification
- Tests: immutable history, undo/redo boundaries, dirty restore, reorder/duplicate/remove, element property mapping, codec bounds/invalid shapes, save success/conflict/invalid/permission/remote failure, double-save prevention and dirty navigation.
- Widget matrix: 360/600/900/1200 widths, RTL/LTR, light/dark, loading/error/permission/built-in/read-only/dirty/saving/invalid/preview-failure.
- CI is the authority for Analyze + five shards + gate. No local Flutter/Dart execution is claimed.
- Manual visual review and physical printer validation remain separate; do not claim physical output verified.
