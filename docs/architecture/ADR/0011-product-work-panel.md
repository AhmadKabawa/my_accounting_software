# ADR 0011 — product work panels and variant scope (CAT-09)

Status: accepted design; implementation is gated pending verification.

## Decision

- Shared task context is a lightweight model identity read (one request).
  The selected module owns its own loading, permission and mutation contract.
  A direct task route must not build the product-detail tab tree.
- The Core WorkPanel owns responsive docking, sheet presentation, explicit
  close, and selection scope. Catalog shared owns the typed VariantScope and
  picker. Groups, combinations, saved identifiers and explicit exclusions
  resolve to a deduplicated set; temporary draft keys are never sent as IDs.
- The costs feature owns accounting and market cost RPCs. Market/purchase cost
  are different measures. Financial writes require explicit scope, reason,
  preview, atomic accounting/audit effects and server enforcement.
- Scope is independent of visible rows and UI filtering. Product detail tabs
  retain independent queries, load only when activated, and show inactive
  filter markers. Quantity and summary are read-only.
- Backend capability is separate from view/act access: unverified capability
  defaults to hidden. No Flutter migration execution.

## Release

`PRODUCT_WORK_PANEL` defaults false. On a verified test build, set it true
with `PRODUCT_WORK_PANEL_PILOT_ROLE=ACCOUNTANT` (default pilot role). Only
after verification may a deployment set `PRODUCT_WORK_PANEL_ALL_ROLES=true`.
Role flags are release criteria, never authorization. RLS and module permissions
remain mandatory even when the all-role switch is enabled.

`WORK_PANEL_COST_BATCH`, `WORK_PANEL_PRICE_BATCH` and
`MARKET_COST_AVAILABLE` default false.
Do not enable until relevant migration and regression evidence exists.
See [backend contracts](../../backend/work-panel-contracts.md).

## Consequences and incomplete adoption

Legacy edit paths still exist until their contracts and scope adoption are
verified; the flag does not certify them. No production release was performed.
The architecture guard enforces endpoint ownership and direct product detail
overlay boundaries. Runtime request counts and layout regressions must pass
before release. See [historical specification](../../design/specs/CAT-09_product_work_panel.md)
and [execution criteria](../../design/specs/CAT-09_product_work_panel_execution.md).
