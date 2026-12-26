# Recipe for a short transaction dialog

Use when the operation fits a single form and a summary footer. Classify the parent list or document independently. Follow the [screen standard](../screen_standard.md) and [defaults and context](../defaults_and_context.md).

- Open showTransactionDialog with EntityEditor. Use the token-based large desktop width and the full-height phone sheet.
- Use FormSection, FormFieldRow and the shared field shell. Show operation context, select parties by the actual operation type and preserve the account currency while entering amounts.
- Give the shared modal the only scrollable body. Pass the fixed summary in footerSummary. Configure a primary and meaningful secondary action, such as Post and Save draft, when both are supported.
- Preserve the shared validation, error handling, busy guard and dirty-exit confirmation. Keep the entered values on failure and maintain action-level permissions.
- Verify phone and desktop, Arabic and English, input validation, saved-state behavior and close/back handling during busy and dirty states.
