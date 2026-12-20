# fix/shell-sidebar-countries-colors

## Delivered on this branch
- Countries is included in the Catalog sidebar descriptive-classification group after Age Groups; Catalog Hub now places it in the same group.
- Sidebar phone group headings are independently foldable, have a minimum 48dp hit target, expose expanded state through Semantics, and show an active-group indicator. Open group state is retained for the current app session; an active route group is opened when no saved group state exists.
- Sidebar expansion animation uses AppMotion.duration, which resolves to zero when reduced motion is requested.
- Light sidebar surface and selected colors are sourced from ColorScheme tokens; selected and group-active states use primaryContainer/onPrimaryContainer and primary accents. Existing dark-theme behavior continues to derive from its ColorScheme.
- Color HSL/HEX helper and expanded unit test source cover short/long/alpha HEX, malformed input, neutral/warm families, and partial case-insensitive HEX queries.
- The helper is deliberately not connected to client-side page sorting/filtering: Colors uses remote pagination, so doing that on one fetched page would be incorrect.
- Backend hue-family/filter/sort contract is documented in docs/backend/COLORS_HUE_FAMILY_REQUEST.md; no backend schema/function changes were made.

## Verification status
- Source tests were updated for Countries route membership, sidebar group sizes, and helper edge cases. They are authored but not executed in this GitHub-only workflow.
- No Flutter SDK or local command execution was available; dart format, flutter analyze, and flutter test were not run locally.
- CI status/workflow queries for commit a2a7ec1 returned no runs or status checks. Do not treat CI as green until GitHub reports actual results.
- WCAG contrast and visual goldens still need execution/verification in CI or a visual test environment.

## Remaining constraints
- Hue sorting/filtering requires backend-generated hue/saturation/lightness/family fields and server query support, then must be integrated with the existing multi-sort contract without violating P-18.
- No merge into vscode has been performed.
