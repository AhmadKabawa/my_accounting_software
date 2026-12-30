# B-39 — image validation and permission evidence

The approved test project `mgtkjmkaydqrugvhplci` exposes the product and color attachment/removal routines to authenticated callers and denies anonymous execution. The catalog definitions of all four public routines require `catalog.manage`. The attach routines also call `erp.validate_image_path(text)`, which validates syntax and requires a row in the `product-images` bucket.

The [read-only role probe](applied_migrations/2026-12-29/tests/b39_image_path_readonly_probe.sql) returned `Validator cases and both attachment permission denials passed`. An existing test object path passed the validator; empty and missing paths returned ERP22. With an authenticated SQL role and a synthetic identity lacking grants, both attachment calls returned ERP16. The probe did not disclose object names or modify storage.

The delete routines remove image metadata and return object information. They were inspected in the catalog; no delete path was executed. Authorized attachment, real HTTP/JWT, removal and orphan-object policy remain separate acceptance items. No production work.
