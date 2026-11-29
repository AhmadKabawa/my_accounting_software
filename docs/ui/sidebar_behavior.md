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

## Refinements (tablet and desktop)

* **Unsaved-changes dot.** A small dot on a module icon means its branch holds
  a dirty form (`UnsavedChangesGuard.dirtyBranches`). The dot refreshes after
  the frame, because the guard may notify in the middle of a build. Screen
  readers hear "Unsaved changes" as the icon's value.
* **Narrow desktop.** Below 1440px the docked panel starts folded, because the
  page keeps its 1200px maximum only when rail (88) + panel (272) + 1200 fit.
  This is a default, not a choice: nothing is saved until the user folds or
  unfolds it, and a saved choice always wins. It is read once, when the shell
  mounts; resizing the window afterwards does not move the panel.
* **Scroll to the page shown.** When the page changes, or the panel opens, the
  panel scrolls so the active row is in view (centered).
* **Names under the icons (optional).** A button at the bottom of the rail
  shows or hides a short name under each icon (off by default, saved in
  `StorageKeys.sidebarRailLabels`). The tooltip stays either way.

## Phone

* The drawer is the tree (`AppSidebar`): one section open at a time, children
  under their headings. **A parent opens/closes its list on one tap; its own
  page is the "Overview" row inside the list.** The old double tap is gone (it
  was hard to discover on touch and delayed every single tap).
* A choice closes the drawer, then navigates (the guard still applies).
* Reselecting the active bottom-bar tab resets the branch to its root.
