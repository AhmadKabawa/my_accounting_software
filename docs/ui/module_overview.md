# Module overview contract

[Template card](templates/module_overview.md).

## Purpose
A module overview is the landing page for a sidebar module that has multiple child routes. It gives users a searchable, grouped directory of the module's existing destinations. It is not a dashboard: do not invent metrics, actions or destinations.

## Shared Core API
- `AppModuleOverviewTemplate` owns the page frame, localized search, section headings, responsive wrapping and no-results state.
- `AppModuleOverviewSection` groups related entries under a localized heading.
- `AppModuleOverviewEntry` describes one real destination: icon, localized title/description and an explicit route callback.
- `AppModuleOverviewCard` is the default tappable card. Use `cardBuilder` only when the feature has real additional content (for example, an authorized server-backed count); do not duplicate the common frame or search behavior.

## Feature ownership
- The feature owns route paths, AppKey translations, access policy, data loading and any feature-specific supporting content.
- Never import feature code into Core. Core accepts AppKey, AppIconData, callbacks and optional widget builders only.
- Include only destinations that exist and are reachable in the current feature. Keep sidebar children and overview entries aligned.
- A card must navigate to its configured route. Do not render disabled or placeholder cards for planned work.
- Keep all permission checks at the feature route/data boundary. Hiding a card is a UX choice, not authorization.

## Search and grouping
Search matches the localized section heading, entry title and description. A section-heading match reveals all entries in that section. Empty results use the feature's localized no-results key. Group headings organize entries; they must not make child routes unreachable.

## Sidebar behavior
Modules with children use the Core sidebar's Overview row to navigate to the module root. The root route must render the module overview. Preserve existing child paths and unsaved-change navigation guards. The sidebar remains the canonical tree; do not create a second independent navigation model.

## Verification
- Verify every overview card opens the matching existing route.
- Verify search by title, description and section heading, plus no-results.
- Verify RTL/LTR, light/dark, narrow phone and desktop widths, keyboard focus and screen-reader labels.
- Verify direct deep links, route registry/protected-route classification and existing permissions.
- Run targeted widget tests, `dart format`, `flutter analyze` and the relevant architecture/localization tests. Record commands actually run; do not claim visual verification without device/browser evidence.
