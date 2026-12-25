# FX-71 operation rate selection

Apply [FX-71](71_fx_rate_field.sql) after the [December 25 FX batch](../applied_migrations/2026-12-25/README.md) and before deploying the client that reads `purchase_invoices.fx_selection`. The public quote, draft, posting and cost RPC signatures used by the published client remain available. On the observed deployed policy `COST_PURCHASE=BOOK`, the published cost preview and the server use the same valuation rate.

- The purchase and cost quote RPCs return `default_side`, `buy_quote`, `book_quote`, `sell_quote`, `rate_id`, `max_deviation_percent`, `min_quote` and `max_quote`. Amounts and bounds are units of the selected currency per unit of base.
- Purchase saves can send `fx_selection` with `side`, `quote` and `rate_id`. The existing `exchange_rate` stays the base multiplier at column precision. The trigger validates the selected quote, records its snapshot and audit fields, and calculates draft `total_base`. Posting uses the saved quote. Legacy clients can still submit the multiplier.
- Cost writes use the selected rate for their base valuation. `fx_book_quote` records the approved book quote for comparison. Manual adjustments retain the actor and default reference as well as the exchange-rate row ID. The cost adjustment reason is still required. The exchange-rate override reason is optional.
- An approved numeric match is treated as an approved selection. A distinct manual quote requires `fx.rate.manual` and the inclusive bounds resolved from `FX_MAX_DEVIATION_PERCENT`.

Run [SQL acceptance](71_fx_rate_field_tests.sql) on a database with FX-71 in a transaction. The test owns its fixtures and ends in `ROLLBACK`. The [schema rollback](71_fx_rate_field_rollback.sql) restores the earlier functions, triggers and checks. It is intended for use before the new client writes drafts or manual audit records and refuses to discard incompatible records.
