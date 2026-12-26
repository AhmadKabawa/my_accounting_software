# Deferred expenses and period revaluation

The existing deferred expenses route is a CRUD index for posted accrual documents. Display ID, notes, category, date, amount, remaining and open/settled state from the authorized branch. Use engine pagination, server counts and searchable stable ordering. Accrual and settlement use the existing commands and per-payload request IDs in two EntityEditor transaction dialogs. Both preserve date, currency, amount, notes and required branch grants. No default amount.

The existing FX revaluation route lists completed fiscal periods. Display period name, end date and the true revaluation status. Opening a period shows saved positions, account, party, native amount, base carrying value and base adjustment via DetailPageTemplate. Place calculate, post and reverse in the heading, with the current permission and fiscal eligibility checks on confirmation. The optional query parameter uses the existing route.

Both lists use CrudListScreen, preserve retry and distinct empty states, and use two or more real sort keys. Pending additive server reads supply counts and ordered pages. Before deployment, complete legacy reads can provide search and ordering, with unknown statuses and counts clearly unavailable. All historical monetary values use persisted amounts in their known currencies. No exception applies.
