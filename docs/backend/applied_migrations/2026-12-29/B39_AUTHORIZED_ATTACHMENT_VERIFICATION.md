# B-39 authorized attachment on test

On 2026-12-30, a simulated SQL role with `catalog.manage` invoked the two deployed public attachment RPCs on `mgtkjmkaydqrugvhplci`. The [fixture](tests/b39_authorized_attachment_probe.sql) selects existing unlinked Storage paths for each entity type. It successfully attached product and color metadata, asserted normalized alt text, and left both new images non-primary. Duplicate attachments and cross-entity paths returned ERP22. All metadata writes rolled back. The result was `B39_AUTHORIZED_ATTACHMENT_AND_PATH_SCOPE_PASS`.

No storage upload, object mutation or deletion ran. This extends the [validator and denial evidence](../../B39_IMAGE_CONTRACT_VERIFICATION.md). Signed PostgREST, Storage transfer and any deletion case remain separate.
