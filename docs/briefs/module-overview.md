# Module overview — Screen Design Brief

## Purpose and classification
**Type:** module overview (role-filtered navigation hub; not a metrics dashboard).  
**Goal:** the Sidebar's Overview row opens a module landing page that helps users find existing child routes. Home/Profile have no child-route directory and remain unchanged.

**Routes:** `/catalog`, `/finance`, `/pricing`, `/parties`, `/purchasing`, `/organization`, `/settings`.

## Data and permission contract
- Entries are feature-owned, statically declared `AppModuleOverviewEntry` values with existing localized AppKeys, icons and the same `RouteItem` path constants used by `NavBarChild`. The Sidebar remains the canonical navigation tree; the overview is a searchable projection, not a second route authority. No new API, business calculation or database contract.
- Catalog keeps its existing server-backed active/inactive counts in the CatalogAreaCard adapter; no new count is invented or generalized.
- Finance cards use `FinancePermissions.financialRead` for financial accounts and cashboxes, `BankAccess.readDirectory` for banks, and `BalanceScope.readPermission` for balances. Currency and exchange-rate destinations belong to Finance in the sidebar and overview.
- Organization branch card uses `OrgAccess.canListBranches`.
- Parties entries use `PartyAccess.read(PartyKind)`; administration hides print templates without `print.templates.manage`. Purchasing module visibility remains governed by its existing parent permission. Pricing keeps existing route access policy.
- Card hiding is presentation only. Every destination continues to enforce its existing route/data authorization. No permission or backend policy is broadened.

## Core and composition
- `AppModuleOverviewTemplate`: AppPageBody, AppPageHeader, localized live search, grouped sections, responsive Wrap and no-results state.
- `AppModuleOverviewCard`: shared AppCard surface, primary-container icon badge, title/description hierarchy, directional chevron, semantics and tap navigation.
- Search matches localized section heading, entry title and description; a section-heading match reveals its permitted entries.
- The existing DashboardTemplate is grid-only and has no grouped sections or search; extending it would change the Home dashboard contract. The specialized Core template supplies only the missing navigation-directory composition.
- Sidebar child groups and overview sections use the same localized group keys. Catalog has three groups; Pricing has price lists/rules, costs and alerts; Finance has accounts (including currencies and exchange rates), accounting setup and balances; Organization has a structure group; Administration has system and printing; Parties and Purchasing each have one group.
- Phone uses a single Wrap column, tablet/desktop use available card width; AppPageBody/ScreenEngine own page width and scroll. Chevron direction follows RTL/LTR.

## Capability decisions
| Capability | Yes/No | Reason |
|---|---|---|
| Header count | No | This is a route directory, not a result list. |
| Statistics/KPIs | No | No new KPIs; preserve Catalog's existing per-area counts only. |
| Search | Yes | Users need to locate a destination by group, title or description. |
| Filters / clear chips | No | No record dataset or filter contract. |
| Sort | No | Navigation order is intentional and matches the Sidebar. |
| Paging / page-size | No | The route directory is bounded and small. |
| Table | No | Destinations are better represented by cards. |
| Cards | Yes | Each card is a direct route affordance. |
| Grid | No | Use responsive Wrap, not a second grid/scroll owner. |
| View switching | No | One navigation representation is sufficient. |
| Central field visibility | No | No editable fields. |
| Mode persistence | No | No view mode. |
| Selection | No | Cards navigate immediately. |
| Bulk actions | No | No record selection. |
| Add / quick create | No | Creation belongs to the destination page. |
| Edit | No | No entity editing on a module landing page. |
| Duplicate | No | No record is duplicated. |
| Delete | No | No record mutation. |
| Archive / activate / deactivate | No | No record lifecycle actions. |
| Per-row actions | No | The card itself opens the destination. |
| Export | No | No dataset to export. |
| Printing | No | No document output. |
| Empty without filters | No | Each accessible module has at least one real destination. |
| No results | Yes | Search needs a localized no-match state. |
| Loading | No | Route definitions are local; access state is supplied by the shell. |
| Error / retry / stale | No | No new page-level remote data request. Catalog's existing stats remain feature-owned. |
| Refresh | No | No remote directory data. |
| Branch/role access | Yes | Cards mirror existing sidebar/read visibility; routes still enforce authorization. |
| Currency/units | No | No monetary or unit values are introduced. |
| Open detail | No | Cards navigate to existing list/settings destinations. |
| Detail identity / status | No | No entity detail content. |
| Detail sections / tabs | No | Sections are navigation groups, not entity details. |
| Related records / usage | No | No relation queries. |
| Breadcrumb / back | No | These are module-root pages. |
| Confirmation + dirty | No | No mutation or unsaved form. |
| Entity selection | No | No entity picker. |
| Responsive phone/tablet/desktop | Yes | Cards wrap using Core sizing and ScreenEngine. |
| RTL/LTR, language | Yes | All labels use AppKey; directional chevron mirrors. |
| Theme/density/accessibility | Yes | Core theme/tokens, AppCard semantics and AppText are used. |
| Report period/totals/drill-down | No | This is navigation, not a report. |
| Wizard progress/resume | No | No multi-step workflow. |

## States and verification
- Content: localized groups and real child routes only.
- Search no-results: localized module-specific message; clearing search restores all permitted entries.
- Access: inaccessible child cards are omitted where the Sidebar already has a child-read rule; route/data authorization remains authoritative.
- Tests added: Core template search by section/title/description, no-results and tap navigation; all module overview routes registered; every Sidebar child has a collapsible group. Existing Catalog hub tests cover responsive RTL/LTR, light/dark, card count and route navigation.
- Verification still required: run `dart format`, `flutter analyze`, targeted widget tests and `flutter test test/architecture`; review CI and visual rendering on phone/tablet/desktop. Do not claim these checks until completed.
