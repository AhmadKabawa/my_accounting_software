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

* **Rail**: one icon per module (`NavBarItem`), always visible on tablet and
  desktop. The button that folds/unfolds the panel sits on top of it.
* **Panel**: the active module's pages, under headings (`NavBarItem.groups`).
  Every heading folds on its own; the folded set is saved
  (`StorageKeys.sidebarClosedGroups`). The first row, **Overview**, opens the
  module's own page. A module without sub-pages has no panel.
* **Headings only organize.** Every child stays reachable. Catalog uses the
  same three headings as the catalog hub page (Product definition, Properties
  and specifications, Descriptive classification).

| Device | Navigation | Fold |
|---|---|---|
| Desktop / Windows | Rail + docked panel, open by default | Yes. Saved in settings (`sidebarCollapsed`) |
| Tablet | Rail; the panel floats over the page, starts folded | Yes, not saved (the saved choice belongs to the docked panel) |
| Phone | Bottom bar and the tree as a drawer | No; the drawer closes after a choice |

## What a tap does (tablet and desktop)

Precedent: the VS Code activity bar.

| Tap | Result |
|---|---|
| The module you are on, at its root page | folds / unfolds its panel, **no navigation** |
| The module you are on, deeper (a sub-page or detail) | goes back to the module page; shows the panel if folded |
| A module without sub-pages, already shown | nothing (a reselect would reset the page) |
| Another module | navigates; shows its panel if it has one and it was folded |
| The active page in the panel | folds the panel (focus mode), no navigation |
| Another page in the panel | navigates; on a tablet the floating panel closes |
| The Overview row | the module page (same as the rail icon rule above) |
| A heading | folds / unfolds that heading only |
| Scrim or Esc (tablet) | closes the floating panel |

A heading that holds the page you go to is unfolded automatically, so the
page is never hidden. Screen readers get a hint on the active rail icon
("Tap again to fold the menu").

Guards: toggling only after the saved preference was restored; only where
folding is supported (`supportsCollapsibleSidebar`, or a tablet); the
unsaved-changes guard still runs before every navigation.

## Phone

* The drawer is the tree (`AppSidebar`): one section open at a time, children
  under their headings. **A parent opens/closes its list on one tap; its own
  page is the "Overview" row inside the list.** The old double tap is gone (it
  was hard to discover on touch and delayed every single tap).
* A choice closes the drawer, then navigates (the guard still applies).
* Reselecting the active bottom-bar tab resets the branch to its root.
