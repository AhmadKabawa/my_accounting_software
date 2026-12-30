# B-71 purchase return line protection

On approved test project `mgtkjmkaydqrugvhplci`, a branch-scoped SQL actor used the public purchase and return posting RPCs. The [fixture](tests/b71_posted_purchase_return_line_probe.sql) created and posted a synthetic purchase, saved a supplier-credit return, edited its draft line note and checked that the posted return matched the server quote. An ordinary edit after posting returned ERP03. The posted status and original line note were preserved. All rows rolled back. The outcome was `B71_POSTED_PURCHASE_RETURN_LINE_PASS`.

The actor used simulated SQL claims. This adds the purchase-return line path to purchase invoice, payment, journal, and stock adjustment. Signed HTTP and the other posting paths remain open.
