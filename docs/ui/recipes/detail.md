# Recipe — entity detail

[Classify](../screen_type_decision.md) · [Complete the Brief](../screen_capabilities.md) · [Layout](../layout_rules.md) · [Template card](../templates/entity_detail.md)

## Required

- [ ] Navigate using stable ID and existing routes; read scoped entity and distinguish access denied, missing ID, loading, not found and failure. Preserve summary while lazily fetching secondary sections only when useful.
- [ ] Use DetailPageTemplate with AppPageSection cards, scoped summary, state/retry and permitted actions; use directional breadcrumb/back to the actual parent route.
- [ ] Use `AppDetailHeader` for identity, a prominent formatted amount via AppBatchedMoneyText with the amountKpi text type when relevant, status and permitted actions. Show unknown values honestly.
- [ ] Use AppDetailFields inside titled primary sections. A desktop pane needs two AppFieldWidth.medium widths plus spacing.md to show two columns. Phones show one column. Keep labels above values with spacing.xs, and align monetary table cells at the reading end using DataTableColumn.numeric.
- [ ] Place each authorized attachment and real event history in sideSections. The aside follows the fields when the pane is narrow. Confirm that the amount and status are visible before secondary sections.
- [ ] Open the owning entity's shared editor (see [editor contract](../editors.md)); guard unsaved changes where inline editing is justified. Separate read/manage permissions.
- [ ] Check width cap, responsive field/value layout, RTL/LTR, states, and deep-link navigation.

## Optional

- Tabs/AppTabs for long independent groups; inline AppDetailsPanel for quick inspection when split-pane is beneficial; use its actual close/footer/width contract.
- Related usage counts, history, scoped sublists (flat lists use CRUD/read-only engine), print/export if grounded and approved.

## Prohibited

- Duplicating create/edit lifecycle, fetching unauthorized relations, bypassing DetailPageTemplate without a documented reason, unbounded nested scroll or a tab with no purpose.

## Evidence

[ProductDetailsPage](../../../lib/app/features/catalog/products/details/shell/presentation/pages/product_details_page.dart) demonstrates complex detail composition. [PartyDetailPage](../../../lib/app/features/parties/presentation/pages/party_detail_page.dart) uses DetailPageTemplate with breadcrumb, separated role/balance/child sections and EntityEditor dialogs.

Use the optional `DetailPageTemplate.breadcrumb` to keep the same navigable trail in loading, error and content states.
