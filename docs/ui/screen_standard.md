# Mandatory screen standard

Classify every route and independently usable screen in the [decision tree](screen_type_decision.md). Link its Brief from the [screen registry](screen_registry.md). Exceptions require owner approval and a dated entry in the [exceptions register](screen_exceptions.md).

## List

1. Use CrudListScreen and CrudListConfig for the header, scope and authorized create action. Use addMenuEntries with a localized title, icon and short description for each create variant.
2. Place two to four summary cards below the header using statsBuilder and ListStatsBar.standard. Each card has an icon, title, prominent value, loading state and unavailable state. A clickable card must apply a real filter, reflect selection and allow clearing it. Use ListQueryStats to bind asynchronous server counts to the summary bar.
3. Put search, filters, sorting and the view selector above the data. Search and at least two usable sort keys are required. Apply search and filters before paging, with stable server ordering and a unique tie-break. Use AppDateRangeField where the query supports an inclusive range. Use its open-ended constructor for queries that support a single bound.
4. Use the engine for data, pagination, loading, failure with retry, empty results and matching no-results. Preserve row identity and permissions across views.
5. For summary cards, put the icon and label above the value. Use the standard amountKpi value type, AppSpacing.sm card gaps and equal card widths per row. Preserve space for loading and unavailable values.
6. Align numeric table columns to the reading end through DataTableColumn.numeric. Present labels above values on cards, and keep each currency beside its own amount. Use Core spacing for every gap.
7. Verify this reading order at 360, 600, 900 and 1200 logical pixels in both directions and themes. [Expense list configuration](../../lib/app/features/finance/expenses/presentation/expenses_list_config.dart)

## Data and display currency

- Counts come from the server within authorized branch and query scope. Monetary summaries come from server aggregation grouped by currency. Never calculate a list aggregate from the loaded page, mix currency totals or display a placeholder zero.
- If monetary aggregation is unavailable, show server count cards only and add a [backend request](../backend/BACKEND_REQUESTS.md). Render unavailable counts honestly and distinguish them from loading and a confirmed zero.
- Display currency is mandatory for each amount. Use AppMoneyDisplayBatch and AppBatchedMoneyText. Enter amounts in the account currency and show an authorized read-only equivalent when available.
- Keep posted amounts out of live conversion requests. Use AppBatchedMoneyText.resolved with the saved snapshot. If the saved equivalent is unavailable, display the native value and indicate that the equivalent is unavailable.

## Detail

Use DetailPageTemplate with AppDetailHeader in this order. The title and status share the first group, followed by identity, the prominent amount and authorized actions. AppDetailFields uses one column on narrow panes and two on desktop when two AppFieldWidth.medium widths plus spacing.md fit. Keep each label immediately above its value. Place authorized attachments and real event history in sideSections, below primary fields on narrow panes. Distinguish loading, access denial, missing records and retryable failure. [Posted voucher detail](../../lib/app/features/finance/payments/presentation/pages/payment_voucher_detail.dart)

## Short operation

Use showTransactionDialog with EntityEditor and AppFieldShell fields. On phones the sheet fills the safe viewport. On tablet and desktop cap the width at AppComponentSize.transactionDialogWidth (720 and 960 logical pixels) with spacing.lg outside. Use one scrolling body with a fixed footer. Place summary before the secondary and primary actions. Keep permissions, validation and lifecycle rules in the owning feature. [Transaction recipe](recipes/transaction_dialog.md), [Defaults and context](defaults_and_context.md), [Voucher transaction](../../lib/app/features/finance/payments/presentation/pages/payment_transaction_dialog.dart)

## Acceptance

- [ ] The chosen template, controls, real data scope, permissions and loading/error/empty states are documented and verified.
- [ ] Summary cards, search, at least two meaningful sort keys and monetary display meet the list contract.
- [ ] Counts and monetary aggregates use server data and the recorded scope.
- [ ] Field alignment and any defaults are verified in Arabic and English on phone and desktop.
- [ ] Owner-approved exceptions include exact scope, reason and a review date.
