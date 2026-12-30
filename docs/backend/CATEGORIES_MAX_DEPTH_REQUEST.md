# Backend request: optional six-level category depth guard

## Context
The Flutter client now enforces a maximum of six category levels when creating or moving a category and excludes parent-picker options that would place a subtree beyond that limit.

The live schema already has the `categories_no_cycle` trigger on `parent_id` updates. The approved test project now has the category depth triggers from [migration 112](applied_migrations/2026-12-29/migrations/112_category_max_depth.sql), registered as `20261229164703`. The request below describes the original proposal. Behavioral and production verification are tracked separately.

## Request
Consider an optional database trigger/function that rejects INSERT/UPDATE of `categories.parent_id` when the resulting category subtree would exceed six levels.

## Requirements
- Preserve the existing `categories_no_cycle` behavior; do not replace or weaken it.
- Define root as level 1 and reject any resulting path whose level is greater than 6.
- Handle moves of a node with descendants, not only the moved node's own depth.
- Return a stable, documented SQLSTATE/message that Flutter can map to a localized validation error.
- Keep the check transaction-safe so concurrent moves cannot create a seventh level.
- Add tests for root, level 6, level 7, moving a subtree, and concurrent parent changes.
- Do not add a constraint or trigger until the backend owner reviews query cost and lock behavior.

## Current implementation boundary
- Flutter performs the user-facing validation and filters invalid parent choices.
- Supabase currently enforces cycle prevention through `categories_no_cycle`.
- Direct database/API writes can still exceed six levels until this optional backend request is implemented.

## Live verification performed for this task
- `public.categories` has RLS enabled.
- SELECT policy is open to authenticated users.
- INSERT/UPDATE/DELETE policies require `erp.has_permission('masterdata.manage')`.
- `categories_no_cycle` is present in the live schema (see `docs/backend/DATA_MODEL.md`).
