# B-47 batch integrity, published attribute edit and care readback

The [rollback-only fixture](tests/b47_batch_attribute_care.sql) ran on the approved project `mgtkjmkaydqrugvhplci` under simulated catalog and master-data permissions. V1 rejected a duplicate in a three-row color batch via `ux_product_colors_name` and left zero rows. V8 permitted a correctly typed update on a published product but rejected an incompatible type with ERP27. V9 exposed the required attribute kind in the current view, cleared missing-required after a valid value, and read back an authorized linked care instruction.

The sentinel was `B47_BATCH_ATTRIBUTE_AND_CARE_PASS`. It covers the deployed SQL paths only. End-to-end signed PostgREST, Storage upload and authorized deletion cases remain separate. No DELETE was executed and no migration was applied.
