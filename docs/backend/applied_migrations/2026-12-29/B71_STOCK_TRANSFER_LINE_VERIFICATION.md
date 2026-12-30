# B-71 stock transfer lines and migration 54 stale revision

A [rollback-only fixture](tests/b71_stock_transfer_lifecycle_probe.sql) on `mgtkjmkaydqrugvhplci` used an authorized SQL actor and two synthetic warehouses. It seeded value through a stock adjustment, saved the draft transfer, and used the public approve, ship and receive RPCs. Stale draft revision returned ERP22 / `TRANSFER_VERSION_CONFLICT` on the deployed schema. The actor could edit the draft line but ordinary edits while in transit and after receipt both returned ERP03. The note persisted, the source warehouse held zero units and the destination held one.

The fixture returned `B71_STOCK_TRANSFER_LIFECYCLE_AND_STALE_REVISION_PASS`. This is distinct from the stock-adjustment error candidate 120. Claims were simulated; signed PostgREST and committed races remain open.
