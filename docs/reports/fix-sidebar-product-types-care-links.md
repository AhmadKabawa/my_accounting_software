# Sidebar and Product Type Details Fix

- Base branch: `vscode`
- Working branch: `fix/sidebar-product-types-care-links`
- Scope: sidebar navigation, product type relationship UX, and empty successful write responses.

## Changes

### Sidebar

- Decoupled the selected rail/panel module from the currently active route.
- A single tap on a module with sub-pages selects its panel without changing the route.
- Tapping the selected module folds/unfolds the panel.
- Double-tapping a module with sub-pages navigates to its Overview.
- A module without sub-pages still navigates directly.
- The Overview row and child rows remain explicit navigation actions.
- On first use, the active route's group opens; otherwise the first titled group opens. Other groups start closed.
- Added a nullable settings read so an unset preference is distinguishable from a saved empty set (all groups open).
- Phone drawer groups also start with the active route's group, or the first titled group when no child is active; manual group choices are retained for the app session.
- Updated `docs/ui/sidebar_behavior.md`.

### Product type details

- Replaced the special care-instructions presentation with the shared local relationship table.
- Care instructions now have local search and sorting by name, care type, required status, and order.
- Kept the required toggle, remove action, and manual move-up/move-down ordering.
- Added a shortcut from Attributes to the Attributes management screen.
- Added a shortcut from Size Groups to Size Systems management.
- Returning from either management screen forces a refresh of that tab's lookup options without reloading the product type details page.

### Successful write response handling

- PostgREST writes using `Prefer: return=minimal` can succeed with HTTP 201 and an empty response body.
- The API client now treats null or blank-string bodies as successful when the requested result type is `Unit`; non-Unit requests still fail on an empty body.
- Added a regression test for empty 201 write responses.
- Recorded the failure mode in `docs/architecture/KNOWN_PITFALLS.md` as P-23.

## Tests added or updated

- `test/core/network/api_client_test.dart`: successful and unsuccessful empty response cases.
- `test/core/presentation/widgets/app_sidebar/app_double_sidebar_test.dart`: double-tap Overview callback.

## Verification status

- Repository source and test changes were reviewed through GitHub.
- Flutter/Dart executables are not available in this execution environment; `dart format`, `flutter analyze`, and `flutter test` have **not** been run here.
- CI verification is pending the draft pull request.
- No changes were made to Supabase schema or database records.
- No merge into `vscode` was performed.
