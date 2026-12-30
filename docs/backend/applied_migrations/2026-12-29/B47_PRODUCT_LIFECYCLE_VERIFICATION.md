# B-47 catalog lifecycle and type guard

On 2026-12-30, the [rollback-only SQL fixture](tests/b47_product_lifecycle_guards.sql) ran on `mgtkjmkaydqrugvhplci` with simulated `authenticated` claims and `catalog.manage`. It used `create_product_draft` and the same expected-status table writes used by the lifecycle client.

- Direct creation in published status returned ERP29. A missing required attribute was reported by `product_missing_required`, and publish returned ERP28 / `REQUIRED_ATTRIBUTES_MISSING`.
- A complete product published, archived and restored to draft. Changing the published product to a type with a new required attribute was denied using the new type's requirements. After adding a variant, editing the type returned ERP28 / `PRODUCT_TYPE_LOCKED`.
- Rejected operations left the product state and type intact. Deferred constraints were checked. The test returned `B47_LIFECYCLE_AND_TYPE_GUARDS_PASS` and rolled back.

This adds refreshed V7 coverage and one V9 readiness check. Historical behavior for unsupported client transitions and V8 remains documented in [CAT-02 §11.18](../../../design/specs/CAT-02_product_details.md#1118-نتائج-تحقق-v7v8-على-قاعدة-الاختبار--2026-12-09). Signed HTTP, V9 care instructions and the remaining matrix stay open.
