# Variant tasks and SKU rows (CAT-09)

1. No operation on variants except through **VariantScope**. Choose the model,
   colour, size, combination, groups, or explicit variants (with exclusions)
   and preview the resolved ID set before executing. Search/filter state is
   not an implicit mutation scope. Draft identifiers cannot be sent to a
   backend operation. For batches above 500 show the partitions explicitly;
   preserve server atomicity per submitted batch.
2. No screen of raw SKU rows except an explicit report. Task pages prioritize
   product identity and the selected scope, not a second product-details
   tab tree. Reports may show variant rows where the row-level evidence is
   needed for the documented report purpose.

Use Core WorkPanel, shared ScopePicker, tokens, AppKey, existing failure and
loading widgets, and the screen brief. A read-only mode must never present an
enabled mutation; an undeployed contract is hidden, not an error on opening.
A task open has a loading state immediately, one context request and at most
one module request. Other tabs must remain unloaded.

The pilot flag is not an authorization layer. See
[ADR 0011](../architecture/ADR/0011-product-work-panel.md).
