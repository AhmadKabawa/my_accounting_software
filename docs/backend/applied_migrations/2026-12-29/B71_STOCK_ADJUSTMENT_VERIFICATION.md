# B-71 stock adjustment line protection

On approved test project `mgtkjmkaydqrugvhplci`, the [rollback-only fixture](tests/b71_posted_stock_adjustment_line_probe.sql) saved a synthetic stock adjustment through `save_stock_adjustment` in an empty warehouse. The in-scope authenticated actor edited a draft note and posted the adjustment through `post_stock_adjustment`. A subsequent ordinary line edit returned ERP03. The adjustment remained posted, the draft note remained unchanged, and the inventory balance showed exactly one counted unit. SQL claims were simulated and the fixture rolled back.

The outcome was `B71_POSTED_STOCK_ADJUSTMENT_LINE_PASS`. Together with existing purchase invoice, payment and journal evidence, this covers four posting paths in SQL. Signed HTTP/JWT and remaining posting paths are open.
