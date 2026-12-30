# T-B3 transfer balance visibility evidence

The [rollback-only SQL fixture](tests/t_b3_finance_manage_balance_visibility.sql) ran on `mgtkjmkaydqrugvhplci` on 2026-12-30. It created a synthetic bank contribution through the existing public posting RPC to establish a nonzero scoped bank balance. In SQL role `authenticated`, actors with one finance grant at a time used the deployed transfer balance view.

| Claims | Result |
| --- | --- |
| Branch-scoped `finance.manage` | The account row was visible and incorrectly returned zero. |
| Same branch, `finance.view` | The view returned the actual nonzero balance. |
| Other branch, `finance.view` | The view returned no account row. |

The test returned `TRANSFER_BALANCE_FALSE_ZERO_REPRODUCED` and rolled back. It used simulated claims, with no signed JWT or PostgREST call.

The invoker view coalesces a left join to zero after transaction RLS removes the ledger rows. The account policy includes `finance.manage`; the transaction policy requires a separate read permission. Keep raw ledger access scoped. Review the transfer picker and balance decoding for an unavailable balance before changing the existing view. A transfer-only aggregate, if needed, must check the intended finance grant and operating branch, preserve POS cash visibility restrictions, and avoid granting direct access to underlying transactions.
