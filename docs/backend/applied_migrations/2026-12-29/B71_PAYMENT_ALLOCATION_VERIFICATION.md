# B-71 payment allocation protection

On approved test project `mgtkjmkaydqrugvhplci`, the [rollback-only fixture](tests/b71_posted_payment_allocation_probe.sql) created a bank advance for a customer, edited a draft allocation note and posted through `post_payment`. The same authorized actor attempted an ordinary allocation edit and received ERP03. The payment remained posted and the original note was preserved. The SQL probe used simulated claims and returned `B71_POSTED_PAYMENT_ALLOCATION_PASS`.

The test covers the allocation trigger independently of payment-line protection. Signed HTTP remains open.
