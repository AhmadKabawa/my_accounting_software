# B-71 sales and sales return line protection

On `mgtkjmkaydqrugvhplci`, a [rollback-only fixture](tests/b71_posted_sales_return_lines_probe.sql) seeded one unit in a synthetic warehouse and posted a sale through the deployed public RPC. The authorized SQL actor's ordinary update succeeded on the draft sale and returned ERP03 on the posted sale line. The fixture then used the actual Flutter backend entry point `create_and_post_sales_return` for a named customer credit. A subsequent ordinary edit returned ERP03. Both documents remained posted and the return line stayed unchanged.

The SQL probe used simulated JWT claims and returned `B71_POSTED_SALES_AND_RETURN_LINES_PASS`. The legacy direct posting routine is not granted to authenticated callers and was not used. Signed HTTP and frontend flow acceptance remain open.
