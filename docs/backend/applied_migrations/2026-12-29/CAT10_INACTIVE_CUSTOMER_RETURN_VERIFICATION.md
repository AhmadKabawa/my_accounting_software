# CAT-10 inactive customer assignment

On approved test project `mgtkjmkaydqrugvhplci`, the [fixture](tests/cat10_inactive_customer_return_denial.sql) ran the deployed `create_and_post_sales_return` entry point under simulated claims. An actor with all assignment capabilities tried to use a new inactive customer for credit on a posted anonymous sale with a returnable line. The server returned `ERP22 / RETURN_CUSTOMER_INELIGIBLE`. No return or receipt was recorded.

The result was `CAT10_INACTIVE_CUSTOMER_RETURN_DENIAL_PASS`. The transaction rolled back. The original sale was used as a source only. This establishes the inactive assignment denial in SQL and does not establish signed REST, cash refund or committed concurrency.
