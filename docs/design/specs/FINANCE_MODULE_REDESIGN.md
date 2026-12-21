# Finance module — batch 2 design brief

Existing bank, bank account, cashbox, cashbox currency, financial account and
categories/reasons CRUD lists retain their list engine, paging, search, sort,
table/cards, current permission checks and mutation contracts. No bulk,
duplicate or delete: the current contracts offer status changes, not deletion.
No new dashboard, statistics, backend table, financial calculation or migration.

* Bank accounts: /finance/banks/:id/accounts; cashbox currencies:
  /finance/cashboxes/:id/currencies. Each is a flat scoped CRUD list, not an
  expandable tree. Resolve persisted parent by ID (including inactive records),
  display its identity/status, reject invalid/missing IDs and denied branches.
  Use route history and a parent link. Loading, denied, error/retry and empty
  states use shared page/empty components. Preserve all existing add/edit/toggle
  permissions and inactive-parent constraints.
* Editors: EntityEditor with FormSection and FormFieldRow. Bank name/code;
  account name/number, explicit global or allowed branch and currency;
  cashbox name/code/operating branch; cashbox currency (add only); financial
  account name, source type/source and optional GL mapping. Immutable source
  fields stay immutable. Preserve validation, normalized dirty comparison,
  cancellation, retry, restoration, shared save outcome and busy blocking.
* Expense categories/payment reasons: retain fields, type-specific validation,
  active/postable GL selection and repository behavior; split the monolith into
  domain/data/presentation; use the shared editor and translated enum labels.
* Folder ownership: all six lists already belong to finance; no unrelated
  physical move here (currencies/FX belong to batch 4). No Core API change
  expected. Screen registry and editor debt updated with implementation.
* Verification: CI is available; local Flutter/Dart and device rendering are not.
  Check route lookup, access, editor outcomes and existing responsive matrices
  through CI. Real backend RLS and manual device visuals remain unverified.
