# Screen Design Brief — product quick actions
- Type: entity detail/work panel; CRUD product list keeps its existing engine and disclosure. Product preview reuses the matrix, not another route or data source.
- Identity: server product name, code, primary image; one compact header, current action title, top Core AppMenu, cost/price/history shortcuts and shared WorkPanelShell close/footer. No nested card, no unrelated stats, no extra primary action.
- Scope: exact server variant IDs, preserved when switching; existing ScopePicker/ScopeSummary. Read-only modules remain read-only. Confirm before discarding changes; disable navigation while executing.
- Data: B4 identity once per panel, B78 facts only when preview is chosen, B9 rollups in batches, 43 context overload, 44 paged product costs, 51 additive currency projections. Visible modules require server-derived access; display currency code returned by backend, never an ID or fabricated conversion.
- States: existing Core loading, retry, empty, read-only, dirty guard, error and success feedback. Missing values remain unknown; no network fetch from individual matrix cells.
- Layout: same Core shell for cost, price, quantity, barcode, unit, status, preview and history. Existing responsive matrix grouping; test at 360/600/900/1200, RTL/LTR, light/dark. No recipe exception.
