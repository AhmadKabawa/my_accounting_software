# Screen Design Brief — cashier workspace

## Scope and flow

- Redesign the registered composite document at `/pos/sale`. Restore the existing AppShell on both `/pos` and `/pos/sale` so selecting a shift, selling and reading the receipt share the same navigation. Keep the route guard and registered POS destination. No new navigation tree or independent CRUD screen.
- Wide RTL, from the leading edge: existing module sidebar, searchable category directory, product catalog, current invoice with fixed settlement. Mirror for LTR. Independent scrolling keeps a long catalog from moving checkout.
- Intermediate width: collapse the category directory to inline filters. Compact width: prioritize the basket and use the existing F2 catalog sheet. Measure remaining space after the sidebar. Prefer LayoutBuilder, theme tokens and scalable type over fixed prototype dimensions.
- Use AppCard, AppButton, AppIconButton, AppTextField, AppScanInput, AppProductCard and the specialized PosLayout. Keep grouped variant rows and quantity controls. Keep the current F2 search, F4 customer, F6 discount, F8 payment and F9 hold shortcuts.

## Data and actions

- PosController owns session, terminal, operator, online state, basket tabs, customer, price list, currency, lines, discounts, estimate and recovery. Only show actual identifiers and server tax when available. Keep Money and existing batch display. Server checkout remains authoritative.
- PosRepository.catalogCategories supplies terminal category ID, name, product count and sales rank. Directory search narrows those rows locally. Use existing user-scoped pins and favorites. Product search, category, availability, sort, offset and limit (60) stay with catalogProducts for the selected terminal/list/currency. Preserve refresh blocking, stale-response checks, retry and reset.
- Preserve session/manager route grants, active branch validation and sales.create for editing. Keep sales.discount for discounts. Payment still requires an editable nonempty basket, online status, sales.post and finance.payments. Retain confirmation, pending recovery, idempotency, receipt printing and read-only posted state. No simulated immediate posting or guessed cash account.
- Keep loading, denial, empty, no matches, service failure, offline, busy and pending states. Preserve branch stock visibility, held baskets and guarded actions. No new allocation, export, attachments, posting, reversal, backend or Core exception. Existing payment and collection dialogs retain their contracts.

## Acceptance

Check pane order in RTL/LTR, width changes with the sidebar, category search, selection, pinning, keyboard focus, price-list and currency refresh, pending recovery and visibility of checkout on short screens. Run Flutter CI on the draft PR. Flutter and Dart executables are unavailable in the editing environment. Real hardware, backend grants and screenshot parity need separate verification.
