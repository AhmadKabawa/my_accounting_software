# Integration report: ui-catalog-final + ui-size-systems

## Branches and merge

- Integration branch: `merge/ui-catalog-final-size-systems`.
- First parent: `fix/ui-size-systems` at `7af0fb8ac424ade9620b36430cf5baae63d8bcbf`.
- Second parent: `fix/ui-catalog-final` at `4b370bc0875e96bc71442ab11ef4cc6bf949dd01`.
- Merge commit: `a419098d858c62bad75f13234e35aca72fc04c1b`.
- Integration PR: #36, closed as merged after the merge commit was pushed to the integration branch.
- Neither source branch was rewritten.

## Merge resolution

- Integrated the 46 changed paths from `fix/ui-catalog-final` on top of the size-systems branch.
- Reconciled the three overlapping size editor files by retaining the size-systems validation, input formatters, keyboard actions and autofill behavior, while adopting the catalog-final editor spacing adjustment.
- Catalog-final changes outside those three files were carried over from its source tree.
- The integration branch now contains both source histories.

## Core follow-ups implemented

1. **Entity-specific delete confirmation title:** `CrudFlowsConfig.deleteItem` now passes `labels.deleteConfirmationTitle` to the shared confirmation dialog instead of always using the generic title.
2. **Runtime breadcrumb labels:** `AppBreadcrumbItem.text` supports database/runtime strings while preserving the existing localized `AppKey` constructor. Size-system, group and size breadcrumbs now include fetched parent names as actual breadcrumb items.
3. **CRUD card subtitle direction:** `CrudCard.subtitleDirection` allows a direction override. Size-system/group/size codes now use this Core API with LTR direction instead of embedding Unicode isolation marks.

## Tests added

- Core delete flow uses the entity-specific confirmation title.
- Runtime breadcrumb labels render as breadcrumb items.
- CRUD card subtitle direction remains LTR inside an RTL layout.

## Remaining work / constraints

- Backend usage-count sorting still needs a backend query/view that exposes sortable usage counts; no client-side page sorting was added.
- Drag reordering remains out of scope; `sort_order` stays numeric and is edited explicitly. No `AppReorderMode` was introduced without a concrete reorder workflow.
- The `size_ranges` table remains a separate data model; the current range dialog generates size rows and does not manage range records.
- Live Backend verification and visual checks (RTL/LTR, light/dark, phone/tablet/desktop) remain outstanding.
- No Flutter/Supabase/app runtime was run locally. CI is the verification source; do not treat tests as passed until the latest run completes successfully.

## Scope

The integration branch includes the two catalog branches and the Core compatibility work required by the size-system UI. No package, migration, archive, or Backend changes were made.
