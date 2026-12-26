# CAT-09 B9 — pending migration 56

**Not applied.** The owner must approve deployment. Apply only after review,
in a disposable clone first. Back up the current view definition and ACL
and verify the 17 existing types, security_invoker and grants. Apply
`56_reorder_levels.sql`, then run `56_reorder_levels_tests.sql` as a
privileged role after setting `b9.test_owner_id` to an authorized disposable test
account's UUID. Tests set authenticated role and check row scope plus the
missing-balance/no-limit cases and reject an empty JWT. Do not use production for fixtures.
Rollback: `56_reorder_levels_rollback.sql` (data unaffected); reload schema.
The old low-stock boundary is inclusive (available <= min), including zero.
The new view uses invoker RLS and explicitly requires inventory.view and
warehouse access. All active warehouse/variant pairs, including unset levels,
can be searched, filtered and sorted before server pagination. Product groups
use category IDs and reference color components; barcodes include active
values. Incoming = scoped in-transit remaining quantity; no cost data.

Write contract: POST variant_reorder_levels with on_conflict=variant_id,warehouse_id
and Prefer resolution=merge-duplicates,return=minimal, one array request.
DELETE uses warehouse_id and variant_id in a bounded list. Separate requests
can partially succeed; the UI retains only failed/unsubmitted changes.
Existing catalog.manage write RLS does NOT restrict warehouses; client scope
is stricter, but not a security boundary. Request a separate owner-approved
RLS hardening migration; regression impact on other catalog editors must be
evaluated. No RPC, no change to 54/55, no live application.
