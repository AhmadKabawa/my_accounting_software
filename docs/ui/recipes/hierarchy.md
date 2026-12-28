# Recipe — hierarchical data

[Classify](../screen_type_decision.md) · [Complete the Brief](../screen_capabilities.md) · [Layout](../layout_rules.md) · [Template card](../templates/hierarchy.md)

## Required

- [ ] Record parent/child relation and access scope (including optional central/unassigned parent, valid depth/cycle policy); never infer parent ID. Use CRUD engine for flat independent lists at each level where it fits.
- [ ] If truly nested/expandable, document exception and compose existing AppPageBody or FormPageTemplate (read-only frame), AppPageHeader/AppCard, AppRowActions and feature child section. Do not claim a generic hierarchy template exists.
- [ ] Show parent identity/status before each scoped child set; load children for selected parent only, distinguish each loading/error/empty/no-results state; retain expansion state without sharing conflicting child data.
- [ ] Gate branch/warehouse read/manage independently and respect RLS. Reuse entity editor/selection rules for additions and edits at each level.
- [ ] Verify parent switch, permissions, empty central scope, responsive reflow, child error/retry and deep link.

## Optional

- Expand/collapse when child count or hierarchy benefits; lazy load, search/filter, child count or deep link when the data/query contract supports them. Use AppCollapsible only if its API matches; avoid nested scroll.
- Separate editor launch or tree navigation if better than a dense inline display.

## Prohibited

- A flat entity list presented as hierarchy solely to evade CrudListScreen; guessing depth/links/cross-branch visibility; independent duplicate editor lifecycle.

## Evidence

[AccountingScreen](../../../lib/app/features/accounting/presentation/accounting_screen.dart) uses AppPageBody and scoped chart/mapping sections; inspect the actual tree contract. [OrgScreen](../../../lib/app/features/org/presentation/org_screen.dart) is now a flat CrudListScreen index with separate branch/warehouse routes; do not treat it as a hierarchy exception.
