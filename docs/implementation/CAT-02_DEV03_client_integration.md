# CAT-02 DEV-03 client integration — 2026-12-01

## Scope of this change

This branch is based on the current `vscode` branch after the DEV-03 backend
reconciliation (PR #56). It adds the Flutter data/domain boundary for the
already-applied test-project RPC:

- `public.save_product_definition(bigint, timestamptz, jsonb)`
- `p_product_id`, `p_expected_updated_at`, `p_payload`
- response: `product_id`, `updated_at`, `color_id_map`, `applied`
- ERP30 remains mapped through the existing `ErpErrorKeys` and
  `ExceptionMapper` path.

The command deliberately rejects unknown top-level sections and the
backend-managed `header.status` / `header.variant_key` fields. The RPC
remains one authenticated POST; no client-side sequence of table writes is
introduced. Only loaded sections should be supplied, and each supplied section
is the complete desired state for that section.

## What this branch implements

- Domain command/result and repository contract.
- Remote data source for `/rest/v1/rpc/save_product_definition`.
- Repository and use case.
- Products feature DI registration.
- Unit tests for command validation, RPC argument/response mapping.

## What this branch does not claim

- No product-details screen, ProductDraftRegistry, dirty-section orchestration,
  draft-creation flow, or tabs have been implemented yet.
- No live REST/JWT request has been run. The current Supabase test project has
  one SUPER_ADMIN identity; dedicated MANAGER/AUDITOR/CASHIER Auth identities
  are not available.
- No test users or data were created, and no T43 cleanup was run.
- No Supabase migration, policy, view, function, or production data was changed.
- No claim is made that B-39, B-44, B-47, or B-48 are closed.
- Flutter format/analyze/test and GitHub Actions must pass before this branch
  can be considered integrated.

## Required follow-up before merging

1. Run the new tests and the full Flutter CI suite.
2. Build the CAT-02 step-3 screen/orchestrator against this saver, keeping one
   save action and submitting only loaded/dirty sections.
3. Exercise the RPC over PostgREST with actual Auth-issued JWTs in an isolated
   non-production environment, including ERP16 and ERP30.
4. Complete B-39 image-path/ownership tests, V1–V16 API acceptance, and the
   per-role RLS matrix.
5. Review the four cost views and all SECURITY DEFINER findings individually;
   do not blanket-revoke or convert them without preserving the cost-access
   model.
6. Obtain owner approval before any test-user provisioning, cleanup, or
   billable Supabase branch operation.
