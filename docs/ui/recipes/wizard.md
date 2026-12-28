# Recipe — wizard

[Classify](../screen_type_decision.md) · [Complete the Brief](../screen_capabilities.md) · [Editor contract](../editors.md) · [Layout](../layout_rules.md) · [Template card](../templates/wizard.md)

## Required

- [ ] Justify multiple ordered steps by real dependencies; if a single form suffices, use the editor. Define step-specific input, validation, permission and transition in a single feature-owned Cubit/domain draft.
- [ ] Use WizardScaffold with controlled currentIndex/onStepChanged, AppStep labels, stepBuilder, validateStep and onFinish. Supply translated back/next/finish keys, dirty/saving/canAdvance and state. The frame uses AppStepper and guarded FormPageTemplate. The feature owns draft and domain validation.
- [ ] Show step title/content/progress and Back/Next/Finish; validate before advancing; retain previous values when returning. Guard exit/branch switching with UnsavedChangesGuard and explicit discard confirmation.
- [ ] On final submit revalidate constraints and authorization, disable conflicting navigation/actions while busy, show localized field/banner errors and retain data for safe retry. Make one final durable create unless an explicitly approved partial-save contract exists.
- [ ] Verify back/forward, missing prerequisites, error, permission changes, no duplicate submit, phone/desktop/RTL/LTR.

## Optional

- Review/summary step when user benefits; optional/skippable steps only if valid; resume only with supported persisted draft/security and stale-data policy; skip for simple create flows.

## Prohibited

- Hidden writes per step, multiple independent form states, unrestricted step jumps, bypass of unsaved/busy guards or new custom shared stepper.

## Evidence

[ProductWizardPage](../../../lib/app/features/catalog/products/details/wizard/presentation/pages/product_wizard_page.dart) owns draft/Cubit, lookup instances and discard handling, delegates to ProductWizardForm; inspect it for workflow, not a generic wizard template.
