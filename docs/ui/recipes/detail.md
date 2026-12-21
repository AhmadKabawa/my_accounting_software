# Recipe — entity detail

[Classify](../screen_type_decision.md) · [Complete the Brief](../screen_capabilities.md) · [Layout](../layout_rules.md)

## Required

- [ ] Navigate using stable ID and existing routes; read scoped entity and distinguish access denied, missing ID, loading, not found and failure. Preserve summary while lazily fetching secondary sections only when useful.
- [ ] Use DetailPageTemplate with AppPageSection cards, scoped summary, state/retry and permitted actions; use directional breadcrumb/back to the actual parent route.
- [ ] Show entity identity/status if defined, then meaningful titled sections of properties, permitted actions and linked records. Show unknown values honestly.
- [ ] Open the owning entity's shared editor (see [editor contract](../editors.md)); guard unsaved changes where inline editing is justified. Separate read/manage permissions.
- [ ] Check width cap, responsive field/value layout, RTL/LTR, states, and deep-link navigation.

## Optional

- Tabs/AppTabs for long independent groups; inline AppDetailsPanel for quick inspection when split-pane is beneficial; use its actual close/footer/width contract.
- Related usage counts, history, scoped sublists (flat lists use CRUD/read-only engine), print/export if grounded and approved.

## Prohibited

- Duplicating create/edit lifecycle, fetching unauthorized relations, bypassing DetailPageTemplate without a documented reason, unbounded nested scroll or a tab with no purpose.

## Evidence

[ProductDetailsPage](../../../lib/app/features/catalog/products/details/shell/presentation/pages/product_details_page.dart) demonstrates complex detail composition. [PartyDetailPage](../../../lib/app/features/parties/presentation/pages/party_detail_page.dart) uses FormPageTemplate and independent dialogs; that is existing debt, not the desired shared detail frame.

Use the optional `DetailPageTemplate.breadcrumb` to keep the same navigable trail in loading, error and content states.
