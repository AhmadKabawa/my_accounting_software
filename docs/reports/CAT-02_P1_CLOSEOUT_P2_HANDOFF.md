# CAT-02 P1 close-out and P2 handoff

**Review date:** 2026-11-30  
**Repository:** AhmadKabawa/my_accounting_software  
**Reviewed baseline:** vscode at 0fbf00a55c3650a535e4112f29858f19ce370acf  
**Supabase project:** mgtkjmkaydqrugvhplci

## Executive status

- **CAT-02 step 1 (Core):** implementation and CI evidence were already present in the baseline. This close-out records that status and aligns the Core map; no Core widget or uploader code was changed in this documentation task.
- **P1 live schema audit:** verified selected size-system relationships, key unique constraints, role definitions, current user-role assignment, and v_color_usage security-invoker option directly against the live database.
- **P1 API behavior:** **not closed**. No real PostgREST request authenticated with a MANAGER/AUDITOR JWT was evidenced. Prior conversation text reported attempts to simulate role policies in SQL transactions, but the connector outputs from those attempts were redacted and cannot be independently audited from this run. They are therefore not counted as verified HTTP/API acceptance evidence.
- **P2:** the documented step 2 may begin with explicit gates below. It must not infer that the full CAT-02 live verification matrix V1–V16 is complete.

## 1. Repository and CI evidence

Latest inspected vscode head: 0fbf00a55c3650a535e4112f29858f19ce370acf.

GitHub Actions run [46522406731](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/46522406731) completed with conclusion **success** on merge commit 6f9305060a837c8677e7af56d3131fd5a723259b. This is the post-merge workflow previously inspected. The preceding PR run reported 1,881 Flutter tests passing and Analyze passing; use the linked run and PR checks as the authoritative logs rather than treating a test count copied into documentation as a new run.

The post-merge workflow is green. No Flutter command was run locally in this environment.

## 2. Live Supabase facts verified in this review

Read-only SQL inspected the live schema:

- size_groups.size_system_id → size_systems.id
- size_groups.gender_id → genders.id
- sizes.size_group_id → size_groups.id
- product_type_size_groups.product_type_id → product_types.id
- product_type_size_groups.size_group_id → size_groups.id
- product_type_size_groups.gender_id → genders.id
- product_size_groups.product_id → products.id
- product_size_groups.size_group_id → size_groups.id
- product_sizes.product_id → products.id
- product_sizes.size_id → sizes.id

The additional origin_node_id → sync_nodes.id foreign keys were also present on the size tables and relationship tables.

Unique constraints observed:
- size_systems_code_key
- size_groups_code_key
- sizes_size_group_id_code_key
- Primary keys on product_type_size_groups, product_size_groups, and product_sizes.

The live public.v_color_usage definition joins colors, product_color_components, and product_colors, and pg_class.reloptions reports security_invoker=true.

Active roles observed: SUPER_ADMIN (id 1), MANAGER (id 2), CASHIER (id 3), AUDITOR (id 7). The live project had one Auth user and one application user-role mapping: username admin assigned SUPER_ADMIN. Thus role definitions exist, but real MANAGER/AUDITOR test accounts do not.

The above is schema/catalog evidence. It does **not** prove API request authorization, trigger behavior, or atomicity.

## 3. P1 verification matrix

| Item | Status | Evidence / remaining work |
|---|---|---|
| Size-system FK graph | Verified | Live information_schema FK inspection; list above |
| genders role/reference presence | Partially verified | FK references to genders.id observed; this review did not re-query every requested genders column |
| Size table unique constraints | Verified | Live constraint catalog; list above |
| v_color_usage | Verified | Live view definition and security_invoker=true |
| Role codes and active flags | Verified | Live roles query |
| Real MANAGER/AUDITOR accounts | Not available | One Auth user only; admin/SUPER_ADMIN |
| RLS policy definitions for the full P1 table set | Not re-audited exhaustively here | Requires a focused policy inventory and mapping each policy to its predicate |
| POST/PATCH/DELETE over PostgREST with JWTs | Not verified | Provision dedicated non-production test identities or use an isolated Supabase branch and actual Auth-issued JWTs |
| Array POST atomicity (V1) | Not verified | Run actual API request with valid + duplicate row, then GET and prove zero partial rows |
| P1 role-based read/write matrix | Not verified end-to-end | Exercise MANAGER, AUDITOR and CASHIER tokens against exact tables/operations |
| Flutter full suite | CI evidence exists | See workflow/PR checks; no local Flutter runtime |

Do not create permanent test users or mutate production catalog records merely to close these tests. Prefer an isolated Supabase development branch or dedicated disposable test project, with actual Auth-issued sessions and cleanup.

## 4. Supabase security findings outside the P1 catalog acceptance scope

Supabase Security Issues reported **4 critical findings** for public cost views configured as SECURITY DEFINER:
- public.v_purchase_items_costs
- public.v_sale_items_costs
- public.v_stock_movements_costs
- public.v_transfer_costs

The linter also reported **54 warning findings** for SECURITY DEFINER functions executable by authenticated users, and a warning that leaked-password protection is disabled.

These findings were not modified in this task. Do not blanket-revoke function execution or convert views to invoker without checking intended callers, grants, RLS behavior, and the cost-visibility model. Create a separate security remediation task; cost-view exposure is a security review priority and must be checked before broadening access to cost-related endpoints.

## 5. P2 handoff and entry gates

CAT-02 implementation step 2 is the **product foundations and CAT-01 integration** stage. It may start after the P1 handoff is accepted, with these constraints:

1. Re-read the current CAT-02 §3, ADR-0004, CAT-01, backend data/API docs, and architecture rules before coding.
2. Keep P1 API/RLS verification open as a tracked gate; do not mark V1 or V10 complete based on schema inspection or simulated SQL claims.
3. Before any product screen consumes a lookup, confirm its live table/view contract and permissions with actual read requests. Step 2's acceptance requires the read/write permission distinction documented in §3.
4. Use a disposable Supabase branch/project and real Auth-issued MANAGER/AUDITOR sessions for P1 HTTP matrix and CAT-02 V1–V16. No production writes for tests.
5. Security findings above remain separate, but the four critical cost views require review before any product work exposes cost-bearing views or endpoints.
6. CI remains the final Flutter gate. No local Flutter execution is claimed here.

## 6. Changes made by this close-out

Documentation-only:
- CAT-02 §5/§8 updated to distinguish live schema facts from API behaviors not yet verified.
- CORE_MAP step-1 status aligned with current code/CI evidence and explicit no-consumer-yet note.
- OPEN_DECISIONS updated with P1/P2 handoff and security findings.
- This report is the detailed audit trail.

No Supabase migration, RLS policy, view, function, user, or production data was changed by this close-out.
