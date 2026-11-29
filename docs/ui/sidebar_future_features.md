# Sidebar: features not built yet and the logic each needs

The double sidebar (rail + panel) is built and tested. These ideas fit it but
are **not implemented**; each needs logic outside the widget, so they are
documented here instead of being half-built. Each entry says where it plugs in.

## 1. Live badges (counts on rail icons and panel rows)
* Examples: low stock, transfers waiting for approval, overdue invoices,
  drafts.
* Logic: counts come from the notification/KPI source (NTF-01), computed live
  per branch and permission; refresh on branch change and on a timer; hide at
  zero; cap at `99+`. Never block navigation while loading.
* Plug-in: `NavBarItem.badge` / `NavBarChild.badge` (a `Stream<int>` or a
  cubit-provided value) drawn by `_RailItem` and `_PanelRow` with `CountBadge`
  (C41). The owner (`AppShell`) provides the data; core only draws it.

## 2. Favorites and recents
* A pinned section at the top of the panel; "recent" = the last N pages
  visited (per user, per branch).
* Logic: storing per user in `AppSettingsManager` (ids = paths); drop paths the
  user can no longer open (permission); a limit and ordering rule; a way to pin
  and unpin from the panel row.

## 3. Search inside the panel and the command palette (Ctrl+K)
* Panel search filters the module's pages. The palette searches every page the
  user may open, then records (invoice number, customer phone, barcode).
* Logic: an index of destinations built from `appDestinations` and
  permissions; records need per-feature search use cases; keyboard handling
  (`Shortcuts`/`Actions`, no package); on the web `Ctrl+K` may be taken by the
  browser: confirm the shortcut per browser.

## 4. Permission-aware groups
* Today the owner filters whole modules (`filterDestinations`). Children and
  headings are not filtered individually.
* Logic: a `permission` on `NavBarChild`; hide a heading with no visible
  child; a module with no visible child falls back to rail-only. Required as
  soon as modules other than Catalog get sub-pages (roles see different
  pages).

## 5. Quick actions at the top of the panel
* Per role ("New purchase invoice", "New transfer"), shown above Overview.
* Logic: action list per module and permission; a route or a dialog opener;
  must respect the unsaved-changes guard.

## 6. "Start here" checklist
* Shown on Home's panel until the first-run setup (FIN-09 / journey 6.2) is
  complete; disappears afterwards.
* Logic: setup progress from the backend; each step deep-links to its screen.

## 7. POS mode
* The Windows POS (T7) is full-screen touch: no rail, no panel.
* Logic: the POS branch declares a "chrome-less" flag; `AppShell` skips the
  sidebar for it and offers a clear way back. Not decided yet: whether the rail
  stays visible for managers.

## 8. Keyboard
* Arrow keys inside the panel, Esc to fold, a shortcut to fold the panel
  (VS Code uses Ctrl+B; clashes with some browsers on the web).
* Logic: focus order rail -> panel -> page; visible focus ring from tokens.

## 9. Resizable panel
* Drag to resize the panel width (saved per user). Skipped: the three fixed
  widths (`AppComponentSize`) already adapt; revisit if 1366px laptops need it.

## 10. Per-module memory of the last page
* `StatefulShellRoute` already keeps each branch's last page when you switch
  modules. If product wants "always open the module page", change `onSelect`
  to reset the branch; this is a product decision, not a UI one.

## Observations found while building
* The catalog hub page lists **Countries**, but the sidebar had no entry for
  it (and still has none, because nothing was to be removed or added). Decide
  whether to add it under *Product definition*.
* Most catalog children used the generic catalog icon; they now use their own
  `AppIcons` (units, size systems, colors, categories...).
* Module count: when more modules are added, keep the rail to about 8-9 icons;
  group them (see `ERP_Screen_Navigation_Map.md`) instead of adding icons.

## Left out of the second pass
* **Sticky group headings while the panel scrolls.** Needs slivers with a
  pinned header of a known height (text scale changes it), so it was not done
  blind. Candidate: `CustomScrollView` + `SliverMainAxisGroup` +
  `SliverPersistentHeader(pinned: true)`, with the height from `AppSidebarStyle`.
  Scrolling to the active row (done) covers the main case.
* **Re-evaluating the narrow-desktop default on resize.** Today it is read
  once at mount (a deliberate choice, so the panel never jumps under the
  user's hand).

