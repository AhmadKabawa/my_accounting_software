# B-47 component and material ratios

The [SQL probe](tests/b47_catalog_component_material_ratios.sql) ran on approved test project `mgtkjmkaydqrugvhplci` on 2026-12-30 using simulated `authenticated` claims for a catalog manager. Explicit constraint checks forced the deferred triggers before rollback.

- V3 accepted a bulk 60/40 split. The trigger rejected a standalone 60% component and a mixture of named and unnamed parts with ERP22. Failed requests left no partial component.
- V4 accepted a bulk 60/40 split and a coordinated 70/30 update in one transaction. An isolated update to 65% failed with P0001, leaving the saved total intact. The deployed materials trigger still uses an implicit SQLSTATE.

The result was `B47_COMPONENT_MATERIAL_RATIO_PASS`. Deletion, the fully empty material-list operation and signed PostgREST remain open.
