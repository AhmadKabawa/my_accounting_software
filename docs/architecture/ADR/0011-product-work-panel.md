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
- View and act checks apply to each module. Unavailable data uses the
  panel's error state. Migrations run separately from Flutter.

## Release

Product task entry points use view permissions in all builds. Module action
permissions and server authorization govern mutations. Cost and price batch
execution default to enabled based on the test database's documented
contracts. Market cost is deferred and its capability defaults to false.
See [backend contracts](../../backend/work-panel-contracts.md).

## Consequences and incomplete adoption

Product history uses the batch RPCs. See the completion brief for the
deployment and endpoint verification status.
The architecture guard enforces endpoint ownership and direct product detail
overlay boundaries. Runtime request counts and layout regressions must pass
before release. See [historical specification](../../design/specs/CAT-09_product_work_panel.md)
and [execution criteria](../../design/specs/CAT-09_product_work_panel_execution.md).
