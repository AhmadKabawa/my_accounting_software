# Defaults and launch context

Resolve each editable default in order:

1. Valid value explicitly supplied by the opening context.
2. Last valid selection for this user, branch and operation type.
3. The only eligible option.
4. The first eligible option in a stable order with a unique tie-break.

Validate against current access, active options, account currency, category and operation type. Each default remains editable. Revalidate on scope changes. Editing retains the record's actual values. A configured category account is a contextual candidate when authorized. Preserve existing behavior when the optional backend metadata is unavailable.

Amounts have no default. A party is preselected only when valid explicit opening context supplies it. Do not select a party using stored preferences, the sole option or the first result.

| Operation | Party shown |
|---|---|
| Supplier payment or advance | Supplier |
| Customer receipt or customer refund | Customer |
| Supplier refund | Supplier |
| Generic refund linked to a source | Supplier or customer according to the source and direction |
| Employee payment or payroll | Employee |
| Expense category SUPPLIER | Supplier |
| Expense category EMPLOYEE | Employee |
| Expense category ANY | Authorized party roles supported by the operation |
| Expense category NONE, account transfer or FX revaluation | None |

Keep authorization and validation on the server for actual saving and posting.
