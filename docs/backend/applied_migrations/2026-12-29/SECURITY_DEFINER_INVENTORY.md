# Authenticated SECURITY DEFINER inventory

Snapshot: 2026-12-30 UTC, Supabase test project `mgtkjmkaydqrugvhplci`. The [per-signature inventory](SECURITY_DEFINER_INVENTORY.csv) records PostgreSQL catalog observations and source evidence. This report is read-only assessment evidence. Actor-level authorization and deployment readiness remain separate decisions.

## Catalog results

- **181 public function signatures across 175 names** are `SECURITY DEFINER` with effective `authenticated` EXECUTE. All 181 also have a direct EXECUTE grant to `authenticated`. Effective `anon` EXECUTE and trigger or event-trigger return types each counted zero.
- All 181 have an explicit function-level `search_path` configuration. The presence of a setting says nothing about the safety of the configured schemas.
- The lexical body markers are overlapping: permission/access/role/scope helper patterns for 142 signatures, `auth.uid()` for 93, branch helper patterns for 61, and warehouse helper patterns for 24. A marker establishes a source reference, and a missing marker requires inspecting delegation and inline checks before drawing a conclusion.
- The catalog dependency scan found zero recorded references from functions, views, policies, triggers, defaults or constraints in the inspected `pg_depend` classes. Separately, a scan of routine source found **37 signatures with routine-name call candidates**. Catalog dependencies can omit calls resolved from procedural bodies. Lexical references can include comments, indirect calls or overloaded names.

## Caller evidence

| Class | Signatures | Evidence |
|---|---:|---|
| Flutter endpoint reference | 135 | A path literal, endpoint constant, or traced wrapper reaches the RPC name. For overloaded names, the request payload identifies the referenced signature. |
| Repository documented only | 42 | The name is referenced in the backend contracts, integration guides, test reports or request ledger. External and administrator callers may exist. |
| SQL caller reference only | 1 | `set_model_price_detailed` is referenced by name by `public.set_model_price`. Its client and exact execution paths remain unverified. |
| Deployed Edge endpoint reference | 3 | `reset-password` v2 calls `admin_prepare_password_reset`; `provision-user` v3 calls `my_has_permission` and the JSON-branches overload of `admin_provision_user`. |

The Edge functions were inspected on the approved test project on 2026-12-30. Both Edge functions have JWT verification enabled. `get_my_access` also has an Edge caller and remains in the Flutter class. The legacy `admin_provision_user` overload using branch IDs remains documented-only. These are static callers, without execution or release authorization evidence.

The source search inspected 754 files at [#385's archived-evidence revision](https://github.com/AhmadKabawa/my_accounting_software/tree/def5e599af3e36997f55a8a8b0044b97be63c8f5), comprising backend Markdown and Flutter transport, repository and targeted feature files. CSV file and line references use that revision. Wrapper and overload evidence was checked against call sites for the indirect matches. For example, Flutter's opening-readiness request sends an empty JSON object, and the cost save requests send the four named fields; the branch-readiness and seven-argument cost overloads therefore have separate evidence rows.

Blank cells mean the corresponding evidence was absent in this pass. The helper and SQL caller fields contain lexical references from catalog bodies. The signed JWT column links an existing passing case in the test matrix for six RPC names, with coverage limited to each recorded actor and case. No RPC was invoked for this inventory and catalog results give no runtime coverage.

## Follow-up before changing access

1. Prioritize permission reviews by actual operation and scope. For administrative, ledger, money, stock and pricing writes, trace authorization through delegated helpers and confirm intended application or service callers before proposing policy changes.
2. Verify authorized, denied and wrong-branch or wrong-warehouse behavior on approved fixtures for each applicable signature. Keep execution grants, row-scope behavior and external PostgREST/JWT evidence separate in the record.
3. Confirm which documented paths are published interfaces, which routines can be private helpers and which need more consumer evidence. Treat absent references as unresolved for access decisions.

Reference: [Supabase Advisor lint 0029](https://supabase.com/docs/guides/observability/advisors?queryGroups=lint&lint=0029_authenticated_security_definer_function_executable).
