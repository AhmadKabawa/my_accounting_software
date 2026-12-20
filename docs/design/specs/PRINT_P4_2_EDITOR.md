# PRINT P4.2 — Visual template editor specification

## 1. Screen identity and classification
- Feature: `print_templates`; route: `/settings/printing/templates/:id` (`new` creates; existing ID edits; `?duplicate=1` duplicates).
- Type: **utility / visual document designer**. It edits one print definition but is not a financial composite document (no posting, lines, totals or lifecycle) and not a conventional field-only CRUD form.
- Platform: Flutter Web, online-only. This route is opened from the existing template management CRUD list.
- Purpose: compose a physically sized print layout with predictable preview, without changing backend schema or asset storage.

## 2. Goal and acceptance
A user with `print.templates.manage` can create a custom template, edit a custom template, or duplicate a built-in/custom template; arrange supported elements; edit their properties and page geometry; preview the draft with the print renderer; undo/redo; and save safely.
Acceptance: one canonical codec validation pass; one RPC save; no duplicate submissions; dirty back guard; ERP31 retains draft; ERP32 explains invalid definition; built-ins cannot be overwritten; no unreferenced asset path or upload; no UI action without behavior.

## 3. Sources of truth and known limits
- Domain/model: `PrintTemplate`, `PrintTemplateElement`, `StoredPrintTemplate`, `PrintTemplateCodec`, `PrintTemplateLimits`.
- Element field contract: `ProductPrintFields.registry`; editor catalog is contract-tested for both IDs and types.
- Rendering: `PrintComposer` + the registered `PrintTemplateRenderer` (same renderer used by print execution). Preview data is synthetic and is not proof of physical output.
- Data: remote `PrintTemplateRepository.getAllStored(includeInactive: true)`; save through its `save` path to `save_print_template` RPC. No direct table write.
- Concurrency: existing remote row and `updated_at` travel through `StoredPrintTemplate`; ERP31 means reload/conflict, never overwrite silently. ERP32 is server validation.
- Permission: UI requires `print.templates.manage`; server authorization/RLS remain authoritative. RLS has not been independently verified by this UI task.
- Images: no upload/delete/cleanup. Select only safe asset keys already referenced by templates returned in the remote snapshot. The shared renderer uses a read-only resolver for the public `print-assets` bucket; it validates fetched bytes and image dimensions before save. Unavailable/invalid assets block save and show a localized error.

## 4. Users, access and scenarios
- Editor/manager: `print.templates.manage`; otherwise show denied/load failure and no editable controls.
- Built-in: read-only; duplicate creates a custom draft with a new ID on save.
- Create: open `new`, name the draft, set kind/role/size/margins, add elements, validate and save.
- Edit: load a remote custom template; preserve its identity and concurrency token; edit and save.
- Duplicate: load source, clear draft ID/name, preserve layout, save as a new custom template.
- Conflict: show ERP31 failure, preserve the local draft and require reload/reconciliation.
- Validation failure: keep the draft, surface ERP32 message, and do not navigate away.

## 5. Information and actions
| Information / control | Source | Reason |
|---|---|---|
| Name, kind, printer role, dimensions | Draft `PrintTemplate` | Defines the target output |
| Margins and sheet grid/cell/gaps | Draft `PrintTemplate` | Physical layout geometry |
| Ordered element structure | `template.elements` | Explicit hierarchy and print order |
| Field ID/type | Product print field catalog | Prevent unknown field identifiers/types |
| Selected element properties | Current element subtype | Edit only properties supported by codec |
| Canvas | Composer + renderer output | Accurate engine-backed draft preview |
| Save/dirty/undo/redo | Editor history + RPC result | Prevent silent loss and duplicate saves |

Enabled: add field/static text/barcode/two-column row; add image only when a safe referenced key exists; select/reorder/duplicate/remove; edit field/caption/font/bold/visibility/alignment, barcode type/value/height, image key/size/fit, row children/ratios; edit page settings; undo/redo; save.
Disabled/omitted: search, filters, sort, pagination, KPIs, table/cards/grid modes, bulk actions, delete template, quick-add parties/products, export/import (phase 4), print action, asset upload/delete, Storage mutations.

## 6. Two layout proposals and recommendation
**A — three-panel desktop workspace (recommended):**
```
┌──────────────────────────────────────────────────────────────────────┐
│ Back  Template status                         Undo  Redo  Save       │
├──────────────────┬─────────────────────────────┬─────────────────────┤
│ Structure        │ Physical preview            │ Properties          │
│ + field/text     │                              │ selected element    │
│ + barcode/image  │        [rendered page]       │ type-specific fields│
│ ordered elements │                              │ visibility/alignment│
│ move/duplicate   │                              │ asset key / size    │
└──────────────────┴─────────────────────────────┴─────────────────────┘
```
**B — sequential stacked workspace:**
```
┌────────────────────────────────────┐
│ Back / status / Undo / Redo / Save │
├────────────────────────────────────┤
│ Template settings                  │
├────────────────────────────────────┤
│ Preview                            │
├────────────────────────────────────┤
│ Structure                          │
├────────────────────────────────────┤
│ Selected element properties        │
└────────────────────────────────────┘
```
Recommendation: A only when the actual available content width reaches AppComponentSize.detailContentWidth; B below it to avoid squeezed inspector panels. Use the Core token and LayoutBuilder constraints, not device class or local pixel breakpoints.

## 7. Component choices and rationale
- `FormPageTemplate`: page action bar, loading/error states and dirty navigation guard. Direct `EntityEditor` is not used: this is a canvas/command-history designer, not a field-centric master-data form; feature owns immutable draft/history and codec validation.
- `AppCard`, `AppText`, `AppTextField`, `AppChipSelect`, `AppSwitch`, `AppButton`, `AppSkeleton`, `context.ui`: existing design system; no raw color/spacing system.
- `PrintTemplateEditorHistory`: immutable snapshots and bounded undo/redo; domain-specific and stays in feature.
- `PrintTemplatePreview`: shared composer/renderer, never a parallel painter.
- One additive Core read-only asset resolver is wired into the shared renderer; no new package, migration, RPC, upload, delete or Storage policy mutation.

## 8. Responsive, direction and theme
| Viewport | Layout | Behavior |
|---|---|---|
| 360 phone | Stacked: preview, structure, inspector | Full-width fields; no three-column squeeze |
| 600 / 900 tablet | Stacked sections | Preserve readable field widths and scroll |
| 1200 viewport | Wide layout when constrained content reaches detailContentWidth; otherwise stacked | Simultaneous editing and preview only when space permits |
RTL/LTR: all labels use AppKey; directional layout follows Flutter direction; asset identifiers are LTR. Light/dark: surfaces, text, borders and states use Core theme; verify both. Test matrix: 360/600/900/1200 × RTL/LTR × light/dark.

## 9. States, navigation and validation
- Initial/loading: block edits until remote snapshot is loaded.
- Content: editable only after access and remote availability are confirmed.
- Empty elements: explanatory empty structure; add controls remain available.
- Error/permission denied: fail closed; retry only the safe remote read.
- Built-in: read-only with duplicate guidance.
- Saving: disable mutations/navigation and prevent repeated submission.
- Dirty: FormPageTemplate guard asks before discarding; undoing to initial clears dirty.
- Validate with `decode(encode(draft))`; enforce codec/limits. Save only a decoded definition. Keep draft on ERP31/ERP32/network failure.

## 10. Decisions and proposals
| Decision | Options | Default / recommendation | Approval |
|---|---|---|---|
| Wide-content composition | Three panels / stacked | Three panels only at the Core detail-content width; reversible and suited to a visual editor | No blocker |
| Tablet and phone | Side drawers / stacked | Stacked sections; avoids cramped canvas and panels | No blocker |
| Image selection | Arbitrary key / loaded referenced keys / upload | Referenced safe keys only; upload unavailable under B-76 | No blocker |
| Preview | Approximation / print renderer | Shared renderer; synthetic sample data clearly labelled | No blocker |
No financial, stock, role-model, or backend contract decision is changed by this screen.

## 11. Verification and limits
- Unit: history boundaries, dirty restore, reorder/duplicate/remove/limit; field IDs and types match ProductPrintFields.
- Cubit: remote snapshot required; stale-only load fails closed.
- Widget: viewport × RTL/LTR × light/dark matrix; assert panels present and no Flutter exceptions.
- Architecture: screen registry, route registry, feature imports, raw UI, localization key registry, file-size and no-magic-number guards.
- Environment: local Flutter/Dart unavailable; GitHub Actions is the executable authority. No screenshot/real browser run is claimed.
- Manual: inspect actual canvas/keyboard focus/long labels, choose an existing image key, verify browser back/dirty prompt, then test physical printer output separately. Physical output is not part of automated completion.

**Implementation recommendation:** proceed on the existing P4.2 branch. No unresolved decision blocks phase 3.
