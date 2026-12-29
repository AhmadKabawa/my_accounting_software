# Resumable quick product setup

The Products add menu opens `/catalog/products/new?quick=1`, a wizard
for identity and catalog fields. Identity requires name and product type.
Model code, brand, origin, description and authenticity are optional.
The second step requires a category for quick setup and a primary category
when several are selected. Gender is optional. Only Finish calls the existing
draft create contract. The saved draft is the resume checkpoint.

The quick path opens the product quick-setup route after saving. Colors,
sizes and variants use the existing product editor and matrix save contract.
The final pricing route is a single editor using `FormPageTemplate`,
`CoreEntityPickerField`, `FormFieldRow`, `AppTextField` and `InlineBanner`.
It shows the saved product and affected variant count, a branch price list,
one price in the list currency and one cost in the base currency.
The route requires a selected operable branch and catalog, pricing and
cost management permissions. Product creation uses catalog management.

## Recipe and layout

- Ordered steps, progress, Back/Next/Finish and per-step validation apply.
  `WizardScaffold` owns the frame and navigation guards.
  The existing Cubit retains the inputs and validates before transition or save.
- Unsaved confirmation, busy guards and recoverable errors apply. They preserve
  progress while preventing conflicting actions. Resume applies after creating
  the draft. A separate review step and skippable steps do not apply because
  the draft has required prerequisites and one durable create.
- Desktop: centered form width from Core → progress → active step → actions.
  Final form: product and count → price list → price and cost side by side
  when space permits → guarded actions.
- Phone: progress above one scrolling body, with fields stacked when narrow.
  Keep Core action bars and logical direction for RTL and LTR in both forms.
- Loading uses the Core form state. Missing variants lead to the colors and
  sizes editor or the matrix. If setup is unavailable, the saved product's
  editor remains reachable. Invalid input is explained inline. After an
  uncertain submission, check server status before enabling another save.
  A server receipt identifies completion when the page is reopened.
- Product publication and bulk selection do not apply. This flow initializes
  all saved variants of one draft. No recipe exception.

## Review and verification

The existing wizard used a hand-built frame despite the new wizard recipe.
The existing finance loading failure also displayed only Retry, leaving users
without a direct path to edit the saved variant setup. Use the Core frame and
retain the route to the saved product in the failure state.

Verify desktop and phone in RTL/LTR, Back with input retained, discard
confirmation, prerequisite and permission failures, direct resume, missing
variants, unavailable setup, invalid amounts, save and uncertain-save recovery.
Run the end-to-end finance check on an environment with the backend contract.

[Migration 46](../backend/reference_migrations/46_resumable_product_quick_setup.sql)
checks the exact saved variant set and commits both finance operations and
the receipt together. It rejects existing costs, prices or stock in this
initialization path. The current cost and price operators remain the source
of truth for accounting and pricing effects. The migration is pending on
the named test database and must precede operational verification.
