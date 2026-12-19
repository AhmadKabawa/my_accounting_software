# Central editor contract

## One editor per base entity; one shared lifecycle

- [ ] Decide create/edit/duplicate and permissions in the [Brief](screen_capabilities.md); choose a single feature launcher/editor for the entity. Call it from list, detail, and quick create. Do not make a second editor just for a picker or another route.
- [ ] Use the shared lifecycle for all master-data forms: `CrudEditorDialog<C,S,E>` + `CrudEditorFields` + `showAppFormDialog`. Despite the name, the current dialog is tied to BaseCubit and CRUD add/edit/duplicate labels, not a list page instance. Prefer reuse even from a non-CRUD route if the contract fits.
- [ ] If the contract cannot fit, study why and extend a central, feature-independent editor contract before introducing a new base-entity editor. Record [Core gap](core_gaps.md) and [Core changelog](../core/CORE_CHANGELOG.md). Do not build an editor lifecycle from scratch.
- [ ] Keep fields, draft/validation/business rules, access callbacks, Cubit and DI in the owning feature; Core owns reusable presentation, dirty/validation/effects and action behavior.

## Current source (implemented, not aspirational)

| Component | Contract in code |
|---|---|
| [CrudEditorDialog](../../lib/app/core/presentation/widgets/crud_editor/crud_editor_dialog.dart) | requires BaseCubit, mode, labels, isSaving, outcome, onSave, builder; common Form, validation, busy, dirty, errors from effects; success pops result or true |
| [CrudEditorFields](../../lib/app/core/presentation/widgets/crud_editor/crud_editor_fields.dart) | named text controllers, trim-aware initial comparison, reset/clear/snapshot; caller disposes |
| [AppFormDialog](../../lib/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart) | adaptive dialog/sheet, title/actions, errorKey, dirty/busy/saveEnabled, close protection and header reset/clear actions; feature must supply state |
| [FormPageTemplate](../../lib/app/core/presentation/widgets/app_page_template/app_page_templates.dart) | full-page form, centered 720 cap, dirty guard, states and optional shared FormActionBar with save/cancel; not equivalent to unified entity editor |
| [Brands](../../lib/app/features/catalog/brands/presentation/dialogs/brand_editor_dialog.dart) / [Colors](../../lib/app/features/catalog/colors/presentation/dialogs/color_editor_dialog.dart) | reference feature-owned fields and common CrudEditorDialog lifecycle |

**Debt:** BankEditor, BankAccountEditor, CashboxEditor, CashboxCurrencyEditor, FinancialAccountEditor, BranchEditor, WarehouseEditor, AddressEditor, SupplierNoteEditor and PartyRoleEditor currently instantiate AppFormDialog with feature-owned logic instead of one lifecycle. [Costs editor](../../lib/app/features/costs/presentation/cost_editor_dialog.dart) also instantiates AppFormDialog; compare its CAT-05 spec. Do not call those independent editors the new standard. AppFormDialog is a visual shell, not a central lifecycle by itself. Do not rewrite them as part of a docs-only change.

## Mandatory lifecycle checklist

- [ ] Header: localized add/edit/duplicate mode title and meaningful subtitle only if needed; context (entity, branch, currency) when required.
- [ ] Content: use FormSection, FormFieldRow and AppFieldWidth for titled sections grouped by purpose, field type-based widths, responsive rows, consistent Core components and spacing ([layout](layout_rules.md)); preserve order and keyboard focus.
- [ ] Initial loading: distinguish initial/load failed/ready; do not present blank defaults as loaded edit values; disable submit on failure, retry only safe loads.
- [ ] Validate required values/format, cross-field constraints and business authorization; use AppKey field errors; validate before save and map backend errors to fields or a shared banner.
- [ ] Supply `CrudEditorLabels` and `outcome` mapping to CrudEditorSuccess / CrudEditorFailure(messageKey, fieldErrors: …). Use scope.fields, scope.busy, scope.fieldErrorFor, scope.clearFailure and scope.changed; caller disposes fields.
- [ ] Map isSaving plus extraBusy (uploads/remote checks) and extraDirty (switches, selected IDs, arrays, image). Do not repeat the outer Form provided by CrudEditorDialog. Pass builder content.
- [ ] Disable Save, Cancel, clear/reset, destructive operations and conflicting inputs while saving; show progress. Also enforce at use-case/server level, not merely UI. Never submit twice; mark ready only after durable success.
- [ ] Dirty comparison equals normalized save payload (text trims; include non-text state). Use exact create defaults, loaded edit values or duplicate seed. Change-and-restore is clean. Reset non-text values too, and verify undo if exposed.
- [ ] Clean close immediately; dirty Cancel/Escape/back/barrier/route or branch change asks translated confirmation. Busy cannot dismiss; mobile sheet must not allow drag bypass. Full-page uses UnsavedChangesGuard and prevents busy route leave explicitly.
- [ ] Keep validation errors after failure; preserve user input and retry safe writes according to idempotency policy. On success close once and refresh caller; capture navigator before await and check mounted, never use stale originating context.
- [ ] Fix footer actions to the shared position/order; no feature-specific full-width desktop actions. Apply [duplicate rules](duplicate_rules.md) for seeds and [picker contract](entity_picker.md) for references.

## Composite document exception

- [ ] Use the dedicated document/wizard route only if dependent line editing, allocations, totals, lifecycle or multiple steps do not fit a master-data dialog. Record the reason in the Brief.
- [ ] Reuse AppPageBody, AppPageHeader, AppCard, AppTextField, shared entity picker, AppDataTable/AllocationTable where appropriate, and existing confirmation/message/guard components. Follow [composite document recipe](recipes/composite_document.md).
- [ ] Provide the same sections, draft/permission/validation/dirty/busy/error semantics; no fictional financial transitions or direct POST from widgets. Do not create a general alternate editor framework inside a feature.

See [Core gaps](core_gaps.md) for the missing generic editor and remaining layout contracts. A shared shell improvement must reach all editor entry points using it; migration of existing independent editors is a separate task.
