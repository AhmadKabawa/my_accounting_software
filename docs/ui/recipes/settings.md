# Recipe — settings

[Classify](../screen_type_decision.md) · [Complete the Brief](../screen_capabilities.md) · [Layout](../layout_rules.md) · [Template card](../templates/settings.md)

## Required

- [ ] Identify supported settings and scope (global/branch/user), inheritance and effective value, permission and server validation. Unknown value must not be treated as safe default.
- [ ] Use SettingsPageTemplate with AppPageSection cards, state/scope and optional guarded save. Use AppText for short impact explanations and AppSwitch/AppTextField or fixed enum picker. The frame applies the centered 840 cap.
- [ ] Explicitly show current/effective value and override context if applicable, loading/error/retry/empty, read-only behavior and saved/failure status.
- [ ] Choose one safe commit pattern (immediate verified action or Save with accurate dirty guard). Confirm consequential changes, enforce permission and disable conflicting actions while saving. Do not offer unsupported policy edits.
- [ ] Verify role/branch/user scope and value persistence; check spacing between groups and short field widths.

AppSwitch uses the shared SwitchTheme in light and dark modes. Disabled switches retain a visual distinction between selected and unselected values.

## Optional

- Group/category tabs, scope selector, restore default/override removal, policy preview or audit link only if contract supports it. Omit CRUD bulk, duplicate and stats if no value.

## Prohibited

- Treating policy as ordinary unconstrained CRUD; hard-coded default/policy values guessed by client, adjacent cards without gaps, fake toggle that doesn't persist.

## Evidence

[SystemSettingsScreen](../../../lib/app/features/system_settings/presentation/pages/system_settings_screen.dart) uses FormPageTemplate, policy cards, read-only badge and sensitive-change confirmation; direct adjacent cards/duplicate inner padding and independent lifecycle show why shared layout remains needed.
