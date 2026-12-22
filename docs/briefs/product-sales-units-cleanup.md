# CAT-09: Sales Units cleanup — Screen Design Brief

- Purpose: preserve model identity and independent tab queries, without exposing
  inactive-tab filters as if applied or offering mutations in read-only tabs.
- Hierarchy: section header, toolbar, removable filter markers, table identity
  (colour/size, SKU, status), then tab-specific values. Summary and quantity
  have no task menu; preview remains independent.
- Spacing and touch targets: existing Core FilterBar, AppText, AppBadge,
  AppDataTable and responsive UI tokens. No new hard-coded geometry.
- 360: wrapping toolbar, sheet for filters, primary identity in table.
- 600: wrapping controls and independent sheet.
- 900: tablet layout with table and sheet/dock by available width.
- 1200: desktop dock when available; same identity and tool order.
- Loading: no toolbar-owned variant request; filter options come from the
  preview metadata. Existing tab loading indicators remain local.
- Empty: existing table empty state; other-tab filter marker is removable.
- Error: existing tab banner, no cross-tab request on retry.
- Read-only: quantity/summary retain browsing and preview; no edit/print.
- Partial failure: avoid inventing data; existing per-tab error state remains.
- Verification: filter isolation/return regression and read-only actions;
  Flutter widget/visual checks pending SDK availability.
