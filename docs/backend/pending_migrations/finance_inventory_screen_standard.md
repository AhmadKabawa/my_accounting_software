# Finance summary and expense category metadata

**Pending.** No database application or SQL execution was performed.

- [Migration](finance_inventory_screen_standard.sql), [rollback](finance_inventory_screen_standard_rollback.sql), [isolated database tests](finance_inventory_screen_standard_tests.sql).
- Summary RPCs run with caller RLS and require a branch. Date bounds are inclusive start and exclusive end in the caller's resolved business timezone. Status counts and total count cover the filtered set before paging.
- Monetary rows report posted activity in native currencies. Reversals are separate, and payment amounts are split by direction. These are gross activity measures, not net cash or ledger balances. Monetary values are decimal strings.
- With a payment account filter, counts include matching vouchers and financial totals include only lines for that account.
- Existing categories begin with `ANY` and a null default account. The proposed account is an editable default and must be usable in the active branch. Existing clients can continue reading and writing the previous projection.
- Verify representative authorized data across two branches and currencies, date boundaries, filtered account/line totals, no matches, and JWT transport before connecting the RPCs to list cards.
- Voucher search uses the existing ID, reference and related party name. A separate system-generated voucher number and external document number require a backend contract for generation, uniqueness, legacy fallback and history. See DATA_MODEL.md for the current shared reference column.
- The voucher party picker checks active customer and supplier relationships through caller RLS. Confirm JWT coverage for a role that has only finance.payments. If that role cannot read the relationships, provide a minimal authorized lookup by voucher direction rather than allowing unverified party choices.
- The branch balance view lacks customer and supplier role flags. A branch-scoped view with role predicates or a summary RPC should return authorized counts by role. The current selector retains its role intersection for rows, with summary unavailable in that scope.
