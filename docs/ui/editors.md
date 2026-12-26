# Central editor contract

## One editor per base entity; one shared lifecycle

- [ ] Decide create/edit/duplicate and permissions in the [Brief](screen_capabilities.md); choose a single feature launcher/editor for the entity. Call it from list, detail, and quick create. Do not make a second editor just for a picker or another route.
- [ ] Use the shared lifecycle for all master-data forms: `EntityEditor` + `EntityEditorConfig`, or `CrudEditorDialog<C,S,E>` + `CrudEditorFields` for existing effect-based CRUD editors. Use `showAppFormDialog` for dialog presentation; use `EntityEditorPresentation.page` on a full-page route.
- [ ] If the contract cannot fit, study why and extend a central, feature-independent editor contract before introducing a new base-entity editor. Record [Core gap](core_gaps.md) and [Core changelog](../core/CORE_CHANGELOG.md). Do not build an editor lifecycle from scratch.
- [ ] Keep fields, draft/validation/business rules, access callbacks, Cubit and DI in the owning feature; Core owns reusable presentation, dirty/validation/effects and action behavior.

## Current source (implemented, not aspirational)

| Component | Contract in code |
|---|---|
| [EntityEditor](../../lib/app/core/presentation/widgets/entity_editor/entity_editor.dart) | Generic config, common validation, dirty/busy, read-only/save authorization, loading/error/empty/retry, field errors, dialog/page action shell, success result; feature owns its draft and persistence |
| [CrudEditorDialog](../../lib/app/core/presentation/widgets/crud_editor/crud_editor_dialog.dart) | Compatibility adapter maps BaseCubit effects and CrudEditorFields into EntityEditor; existing mode/labels/spacing and result retained |
| [CrudEditorFields](../../lib/app/core/presentation/widgets/crud_editor/crud_editor_fields.dart) | named text controllers, trim-aware initial comparison, reset/clear/snapshot; caller disposes |
| [AppFormDialog](../../lib/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart) | adaptive dialog/sheet, title/actions, errorKey, dirty/busy/saveEnabled, close protection and header reset/clear actions; feature must supply state |
| [FormPageTemplate](../../lib/app/core/presentation/widgets/app_page_template/app_page_templates.dart) | full-page form, centered 720 cap, dirty guard, states and optional shared FormActionBar with save/cancel; page presentation of unified entity editor, with busy and dirty route protection |
| [Brands](../../lib/app/features/catalog/brands/presentation/dialogs/brand_editor_dialog.dart) / [Colors](../../lib/app/features/catalog/colors/presentation/dialogs/color_editor_dialog.dart) | reference feature-owned fields and common CrudEditorDialog lifecycle |

**Migration completed (UX-006 / PR #290):** [Costs editor](../../lib/app/features/costs/presentation/cost_editor_dialog.dart) now uses `EntityEditor` inside the existing `showAppFormDialog` presentation wrapper. The feature draft, cost precision, currency rules, preview, permission gate and save outcomes remain feature-owned. `AppFormDialog` remains a visual shell, not an independent lifecycle. Do not rewrite them in the Core foundation step; migrate separately using the plan below.

## Mandatory lifecycle checklist

- [ ] Header: localized add/edit/duplicate mode title and meaningful subtitle only if needed; context (entity, branch, currency) when required.
- [ ] Content: use FormSection, FormFieldRow and AppFieldWidth for titled sections grouped by purpose, field type-based widths, responsive rows, consistent Core components and spacing ([layout](layout_rules.md)); preserve order and keyboard focus.
- [ ] Initial loading: distinguish initial/load failed/ready; do not present blank defaults as loaded edit values; disable submit on failure, retry only safe loads.
- [ ] Validate required values/format, cross-field constraints and business authorization; use AppKey field errors; validate before save and map backend errors to fields or a shared banner.
- [ ] For direct EntityEditor, configure state/loadError/onRetry, canSave, isDirty, optional Listenable changes and an async EntityEditorOutcome; return EntityEditorSuccess(result) only after persistence or EntityEditorFailure(messageKey, fieldErrors: …). Use the scope to clear field errors and notify non-text changes. For CRUD adapters, supply `CrudEditorLabels` and `outcome` mapping to CrudEditorSuccess / CrudEditorFailure(messageKey, fieldErrors: …). Use scope.fields, scope.busy, scope.fieldErrorFor, scope.clearFailure and scope.changed; caller disposes fields.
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

A shared shell improvement must reach all editor entry points using it. The generic engine is implemented; the following independent migrations are not part of step 3.

## Migration plan — do not implement in the foundation change

Use paths relative to `lib/app/features/` and existing tests under `test/features/`. In every row preserve the feature's domain draft, permission checks, add/edit behavior, non-text dirty state and save result. Replace only its duplicate form lifecycle, add an editor-specific regression test when none exists.

| Existing editor file | Migration boundary | Test to extend / required regression |
|---|---|---|
| finance/banks/presentation/dialogs/bank_editor.dart | Migrated to EntityEditor; map bank save and dirty/validation | finance/banks/banks_responsive_test.dart; save/errors/access |
| finance/banks/presentation/dialogs/bank_account_editor.dart | Migrated; retain account/currency/branch selection and permission | finance/banks/banks_responsive_test.dart; scoped accounts and invalid values |
| finance/cashboxes/presentation/dialogs/cashbox_editor.dart | Migrated; retain cashbox scope | finance/cashboxes/cashboxes_responsive_test.dart; create/update/access |
| finance/cashboxes/presentation/dialogs/cashbox_currency_editor.dart | Migrated; retain historical currency and duplicate constraints | finance/cashboxes/cashboxes_responsive_test.dart; currency validation |
| finance/financial_accounts/presentation/dialogs/financial_account_editor.dart | Migrated; keep account-type dependent fields and access | finance/financial_accounts/financial_accounts_screen_test.dart; validation and server failure |
| finance/currencies/presentation/dialogs/currency_editor_dialog.dart | Adopt generic lifecycle if independent; preserve country picker, quick create and status | currency editor tests; selection and save failures |
| finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog.dart | Adopt generic lifecycle; keep effective-date/rate validation | exchange rates tests; date/rate constraints |
| org/presentation/dialogs/branch_editor.dart | Already uses EntityEditor; verify parent/branch permission and non-text changes | org/org_cubit_test.dart plus editor widget regression |
| org/presentation/dialogs/warehouse_editor.dart | Already uses EntityEditor; verify branch and status validation | org/org_cubit_test.dart plus warehouse editor regression |
| costs/presentation/cost_editor_dialog.dart | Migrated to EntityEditor in UX-006 / PR #290; keep cost adjustment, precision, currency and target validation | costs/presentation/cost_editor_dialog_test.dart |
| parties/presentation/dialogs/address_editor.dart | Migrated to EntityEditor; retain role/location draft and privacy | parties/party_save_test.dart plus editor widget regression |
| parties/presentation/dialogs/supplier_note_editor.dart | Migrated to EntityEditor; retain supplier context and permission | parties/party_save_test.dart plus note widget regression |
| parties/presentation/widgets/party_role_editor.dart | Migrated to EntityEditor page/dialog; retain post-save address step and partial recovery | parties/party_save_test.dart plus page/wizard regression |

Finance bank, bank account, cashbox, cashbox currency, financial account and categories/reasons editors now use EntityEditor. Retain Brands/Colors as compatibility references. New direct editors group related fields in FormSection / FormFieldRow; the compatibility adapter keeps the historical direct Column spacing and footer. Do not apply the new footer to existing CRUD dialogs by default.

Page editors with a dependent saved-record step or direct-link destination can supply `EntityEditorConfig.onSuccess` (called once after durable success) and `onPageCancel` (called after shared dirty confirmation). Defaults retain the existing Navigator behavior.

Short operations can use `showTransactionDialog` with `EntityEditorConfig.footerSummary` and an optional `EntityEditorSecondaryAction`. Both submit actions use shared validation, busy protection and outcomes. The header close action retains the dirty guard.
