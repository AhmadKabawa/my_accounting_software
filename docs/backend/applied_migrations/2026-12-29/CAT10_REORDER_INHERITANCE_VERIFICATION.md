# CAT-10 reorder inheritance and mixed units

The [rollback-only fixture](tests/cat10_reorder_inheritance_mixed_units.sql) ran on the approved test project `mgtkjmkaydqrugvhplci`. A simulated actor used the deployed reorder policy save and read RPCs. A new variant using the existing default's unit inherited the thresholds without a new policy write. A new variant using a different unit reported `unit_mismatch` and inherited no threshold. The product reported mixed units and a subsequent proposed default returned `ERP22 / REORDER_MIXED_UNITS` with the policy unchanged.

The sentinel was `CAT10_REORDER_INHERITANCE_AND_MIXED_UNITS_PASS`. This is evidence against the deployed 117 contract. No change to the migration or committed fixtures came from this probe. Signed PostgREST and committed concurrency remain pending.
