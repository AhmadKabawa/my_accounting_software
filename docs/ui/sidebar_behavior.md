# Sidebar behavior by device

Source: `lib/app/shell/app_shell.dart` (`AppShell`, `_PersistedDoubleSidebar`),
`lib/app/core/presentation/widgets/app_sidebar/app_double_sidebar.dart` (tablet
and desktop) and `app_sidebar.dart` (phone drawer). Tests:
`test/shell/app_shell_windows_sidebar_test.dart`,
`test/core/presentation/widgets/app_sidebar/`.

## The two steps

```
 desktop   | rail | panel (pushes the page) | page ............... |
 tablet    | rail | page ........ [panel floats over it + scrim] ... |
 phone     | page ............... + drawer (tree) + bottom bar       |
```

* **Rail**: one icon per module, always visible on tablet and desktop.
* **Panel**: the selected module's pages, under headings (`NavBarItem.groups`).
  Every heading folds independently; its folded state is saved in
  `StorageKeys.sidebarClosedGroups`. On first use, the active route's titled
  heading is open; when there is no active child, the first titled heading is
  open. Other headings start closed. An explicit saved preference, including
  "all headings open", takes precedence.
* The first panel row, **Overview**, opens the selected module's own page.
  A module without sub-pages has no panel.
* **Headings only organize.** Every child stays reachable. Catalog uses the
  same three headings as the catalog hub page.

| Device | Navigation | Fold |
|---|---|---|
| Desktop / Windows | Rail + docked panel | Yes. Saved in settings (`sidebarCollapsed`) |
| Tablet | Rail; panel floats over the page | Yes, starts folded; not saved |
| Phone | Bottom bar and the tree as a drawer | Parent and group headings fold; drawer closes after a choice |

## What a tap does (tablet and desktop)

The rail and the page panel are independent, like the VS Code activity bar.

| Tap | Result |
|---|---|
| A module with sub-pages, not currently shown in the panel | Selects its panel and opens it; current page does not navigate |
| The module currently shown in the panel | Folds / unfolds the panel; current page does not navigate |
| Double-tap a module with sub-pages | Opens that module's Overview page |
| A module without sub-pages | Navigates to that module directly |
| A child page in the panel | Navigates to that page |
| The Overview row | Navigates to the selected module's root page |
| A heading | Folds / unfolds that heading only |
| Scrim or Esc (tablet) | Closes the floating panel |

A heading containing the current page is unfolded automatically, so the active
page remains visible. The first rail tap is never used as an implicit route
change when the module has sub-pages; Overview is available explicitly by
double-tap or its panel row.

Guards: every actual route navigation still passes through the unsaved-changes
guard. Panel selection and folding are presentation-only actions.

## Refinements (tablet and desktop)

* **Unsaved-changes dot.** A small dot on a module icon means its branch holds
  a dirty form (`UnsavedChangesGuard.dirtyBranches`). The dot refreshes after
  the frame. Screen readers hear "Unsaved changes" as the icon's value.
* **Narrow desktop.** Below 1440px the docked panel starts folded. This is a
  default, not a saved choice; an existing saved choice always wins.
* **Scroll to the page shown.** When the page changes, or the panel opens, the
  panel scrolls so the active row is in view.
* **Names under the icons (optional).** The rail can show short names under
  each icon; the preference is saved in `StorageKeys.sidebarRailLabels`.

## Phone

* The drawer is the tree (`AppSidebar`): one module section is open at a time.
  Within a section, the active route's group is open; when there is no active
  child, the first titled group opens. Manual group folding is retained for
  the current app session.
* A parent opens/closes its list on one tap; its own page is the Overview row.
* A choice closes the drawer, then navigates (the guard still applies).
* Reselecting the active bottom-bar tab resets the branch to its root.

## Implemented module ownership

Home has no child screens. Catalog and pricing retain their entries. Parties,
purchasing, finance, organization and administration each have their own shell
branch, followed by profile. Organization owns branch/warehouse navigation and
currency/FX navigation; finance owns accounts, cashboxes, banks and categories.
Administration owns system settings and both printing settings and templates.
Existing route paths are preserved (including the currency paths under /finance).
Sidebar filtering distinguishes branch read access from organization management.
The module overview opens an existing readable page, not a fabricated dashboard.
Org's authorized no-branch bootstrap remains standalone so branch creation is possible.


## Module landing pages
Every sidebar module with child destinations has a real root/Overview route. That route renders `AppModuleOverviewTemplate` with the same localized grouping and searchable cards as the Core sidebar. Sidebar child groups and overview entries must stay aligned; the feature owns route, permission and data policy. The shared page/card layout lives in Core so visual changes remain centralized.
