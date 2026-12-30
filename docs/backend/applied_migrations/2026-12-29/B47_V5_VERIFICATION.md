# B-47 V5 — primary barcode uniqueness

The [executed SQL role test](tests/b47_v5_primary_barcode.sql) passed on `mgtkjmkaydqrugvhplci`. It rejected an insert without `catalog.manage`, accepted one primary and one secondary barcode under a synthetic catalog actor, then rejected a second primary specifically through `ux_barcodes_one_primary`. The sibling row in the rejected multi-row statement did not survive. All fixture rows rolled back.

This verifies V5 and atomic rejection for the barcode table statement. It does not establish V1 for the product variant matrix RPC or real HTTP/JWT acceptance. No change to database definitions or production.