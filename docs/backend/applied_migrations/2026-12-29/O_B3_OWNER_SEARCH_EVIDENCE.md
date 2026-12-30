# O-B3 Owner search permission evidence

The [SQL fixture](tests/o_b3_owner_search_rls.sql) ran on test project `mgtkjmkaydqrugvhplci` on 2026-12-30 in a transaction that was rolled back. Under SQL role `authenticated`, `owner.transactions` alone could read both synthetic owner rows but could not join their party identity or find them by party name or phone. `parties.view` alone could see a party but could not see its owner row. Holding both grants preserved name ordering and phone matching. The probe returned `OWNER_SEARCH_RLS_BOUNDARY_PASS`.

The [current Flutter client](../../../../lib/app/features/parties/owners/data/owner_repository_impl.dart#L50) orders by the embedded party and uses a second embedded relation for name and phone filtering. Keep party access governed by its own permission. Verify the actual PostgREST related order, OR filter, pagination and role outcomes under signed JWT before marking the contract accepted.
