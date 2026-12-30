# B-47 variant key, unit and linked options

A [rollback-only SQL fixture](tests/b47_variant_key_unit_and_option_links.sql) ran on the approved test database `mgtkjmkaydqrugvhplci` on 2026-12-30. A simulated `authenticated` actor with `catalog.manage` created two products through the deployed draft RPC and inserted variants through the table contract. Deferred constraints were checked before rollback. The outcome was `B47_VARIANT_KEY_UNIT_AND_LINK_SCOPE_PASS`.

| Case | Observed result |
| --- | --- |
| V2 | Omitting `variant_key` succeeded. A supplied placeholder was replaced with the key derived by the server from the actual variant color. |
| V16 | The deployed draft table accepts a null `unit_id`. An explicit valid unit was retained. This documents the storage contract and does not decide whether a later workflow should require a unit. |
| V13, link validation | A color belonging to another product and a size absent from the product were rejected with 23503 by `fk_pv_color` and `fk_pv_size`. Neither rejected variant existed afterward. Both foreign keys specify no cascade. |

Signed REST/JWT and deletion behavior remain open. No DELETE was executed. This fixture covers V2, draft-level V16 and the linkage part of V13.
