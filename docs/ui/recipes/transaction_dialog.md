# Recipe for a short transaction dialog

[Template card](../templates/transaction_dialog.md).

Use when the operation fits a single form and a summary footer. Classify the parent list or document independently. Follow the [screen standard](../screen_standard.md) and [defaults and context](../defaults_and_context.md).

- Open showTransactionDialog with EntityEditor over the initiating route. The phone sheet fills its safe viewport. Tablet and desktop use the 720 and 960 logical pixel limits of AppComponentSize.transactionDialogWidth and spacing.lg exterior padding.
- Use FormSection, FormFieldRow and the shared field shell. Show operation context, select parties by the actual operation type and preserve the account currency while entering amounts.
- Give the modal one body scroll. Pass the fixed summary in footerSummary. Put amounts at the reading end of their currency group and keep unrelated currencies separate. Place the primary and secondary actions in the shared footer. Use the shared cancel action when there is only one submit.
- In one FormFieldRow, use AppFieldShell for every field. The label block, control height and helper/error slots are shared. Check the control rectangles even when one field is required or has an error.
- Preserve the shared validation, error handling, busy guard and dirty-exit confirmation. Keep the entered values on failure and maintain action-level permissions.
- Verify phone and desktop, Arabic and English, input validation, saved-state behavior and close/back handling during busy and dirty states.

## Reference

The voucher uses the shared footer for Save draft and Post, one body and the current line currency. [Payment transaction dialog](../../../lib/app/features/finance/payments/presentation/pages/payment_transaction_dialog.dart)
