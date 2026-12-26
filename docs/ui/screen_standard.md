# Mandatory screen standard

Classify every route and independently usable screen in the [decision tree](screen_type_decision.md). Link its Brief from the [screen registry](screen_registry.md). Exceptions require owner approval and a dated entry in the [exceptions register](screen_exceptions.md).

## List

1. Use CrudListScreen and CrudListConfig for the header, scope and authorized create action. Use addMenuEntries with a localized title, icon and short description for each create variant.
2. Place two to four summary cards below the header using statsBuilder and ListStatsBar.standard. Each card has an icon, title, prominent value, loading state and unavailable state. A clickable card must apply a real filter, reflect selection and allow clearing it. Use ListQueryStats to bind asynchronous server counts to the summary bar.
3. Put search, filters, sorting and the view selector above the data. Search and at least two usable sort keys are required. Apply search and filters before paging, with stable server ordering and a unique tie-break. Use AppDateRangeField where the query supports an inclusive range. Use its open-ended constructor for queries that support a single bound.
4. Use the engine for data, pagination, loading, failure with retry, empty results and matching no-results. Preserve row identity and permissions across views.

## Data and display currency

- Counts come from the server within authorized branch and query scope. Monetary summaries come from server aggregation grouped by currency. Never calculate a list aggregate from the loaded page, mix currency totals or display a placeholder zero.
- If monetary aggregation is unavailable, show server count cards only and add a [backend request](../backend/BACKEND_REQUESTS.md). Render unavailable counts honestly and distinguish them from loading and a confirmed zero.
- Display currency is mandatory for each amount. Use AppMoneyDisplayBatch and AppBatchedMoneyText. Enter amounts in the account currency and show an authorized read-only equivalent when available.
- Keep posted amounts out of live conversion requests. Use AppBatchedMoneyText.resolved with the saved snapshot. If the saved equivalent is unavailable, display the native value and indicate that the equivalent is unavailable.

## Detail

Use DetailPageTemplate with AppDetailHeader for identity, a prominent amount when relevant, status and permitted actions. Use AppDetailFields for labeled values in two columns on desktop when space permits. Place authorized attachments and event history in sideSections, below the fields on narrow panes. Distinguish loading, access denial, missing records and retryable failure.

## Short operation

Use the [transaction dialog recipe](recipes/transaction_dialog.md) and [defaults and context](defaults_and_context.md). Keep a single body scroll and a fixed footer for summary and actions. Use a common field shell and keep permission, validation and lifecycle rules in the owning feature.

## Acceptance

- [ ] The chosen template, controls, real data scope, permissions and loading/error/empty states are documented and verified.
- [ ] Summary cards, search, at least two meaningful sort keys and monetary display meet the list contract.
- [ ] Counts and monetary aggregates use server data and the recorded scope.
- [ ] Field alignment and any defaults are verified in Arabic and English on phone and desktop.
- [ ] Owner-approved exceptions include exact scope, reason and a review date.
