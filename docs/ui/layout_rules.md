# Layout rules — Core tokens, content width and responsive fields

Read [DESIGN_SYSTEM](../architecture/DESIGN_SYSTEM.md) and the actual [responsive engine](../../lib/app/core/presentation/design_system/responsive/engine/) before choosing layout. Do not create a local spacing or size system. All values below are token baselines (mobile/tablet/desktop), not literal values to paste into Features; resolve through context.ui or token.of(context), which may scale.

## Spacing: never glue unrelated UI together

Source: [app_spacing.dart](../../lib/app/core/presentation/design_system/responsive/engine/app_enums/app_spacing.dart); [AppCard](../../lib/app/core/presentation/widgets/app_card/app_card.dart); [CrudEditorDialog](../../lib/app/core/presentation/widgets/crud_editor/crud_editor_dialog.dart).

| Use | Token and baseline M/T/D |
|---|---|
| Icon/label or inline helper | AppSpacing.xs (4/6/8) |
| Related controls, between buttons, label/header to its content | sm (8/12/16) |
| Between fields within a group / responsive row and run | smMd (12/16/20) |
| Direct field groups in CrudEditorDialog Column (already applied) | md (16/20/24) |
| Card padding (AppCard default) / sibling cards | md (16/20/24) |
| Between sections with titles | mdLg (20/24/28) |
| Separate major unrelated regions | lg (24/32/40) |
| Outer shell-page padding (AppPageBody owns) | md (16/20/24) horizontal and vertical |

- Use `context.ui.spacing.gap(AppSpacing.smMd)`, `context.ui.padding.all(AppSpacing.md)` and directional alignment. Do not add another gap if the parent already supplies it.
- For direct CrudEditorDialog Column children the engine assigns spacing.md and strips ordinary Gap children; do not stack duplicate vertical gaps. Inside custom rows/sections apply the table. AppTextFieldStyle supplies field padding (md horizontal, smMd vertical); do not pad each field again.
- Use AppCard rather than decorative nested containers; a single card already has md padding. Use Wrap with spacing/runSpacing for related controls. Section title followed by content with sm, not touching.
- Tokens: [app_enums.dart](../../lib/app/core/presentation/design_system/responsive/engine/app_enums.dart) and its parts (AppSpacing, AppRadius, AppComponentSize, AppIconSize, AppFontSize, AppBorderWidth, AppElevation, AppDensity, AppGrid); [app_motion.dart](../../lib/app/core/presentation/design_system/tokens/app_motion.dart); theme [app_colors.dart](../../lib/app/core/presentation/design_system/theme/app_colors.dart), [semantic colors](../../lib/app/core/presentation/design_system/theme/extensions/app_semantic_colors.dart), [SaaS colors](../../lib/app/core/presentation/design_system/theme/extensions/app_saas_colors.dart). Use context.ui.theme and AppTextType roles; no inline colors/durations.

## Maximum width and scroll ownership

[ScreenEngine](../../lib/app/core/presentation/design_system/responsive/engine/screen_engine.dart) current maxContentWidth = available (infinity) on mobile, 720 tablet, 1200 desktop; device desktop >=1200 width, otherwise shortest side >=600 tablet, else mobile. compactContentBreakpoint = 720. Actual pane width can be narrower; decide with LayoutBuilder constraints, not full MediaQuery width.

| Screen | Enforce cap / frame |
|---|---|
| CRUD / flat history | CrudListScreen → ListPageTemplate → AppPageBody, actual 720/1200 caps (phone fills padded content). |
| Documents / hierarchy / report | AppPageBody same caps, reduce narrow child form groups; no second scroll around it. Detail panel has AppComponentSize.detailsPanelWidth (360 all). |
| Dialog form | showAppFormDialog uses AppComponentSize.formDialogWidth (480/600/720; phone sheet uses available width). |
| Single-column full-page form / wizard | AppComponentSize.formContentWidth (720) — exact cap; enforced by shared template in step 2, not yet applied to existing consumers. |
| Settings page | AppComponentSize.settingsContentWidth (840) — exact cap; template scheduled for step 5. |
| Entity detail | AppComponentSize.detailContentWidth (1100) — exact cap; template scheduled for step 5. |
| Dashboard | DashboardTemplate exists (cards grid). Require shared AppPageBody-equivalent cap in future Core; its current grid has own scrolling and no max-content wrapper. Do not nest a GridView with unbounded height. |

- Center horizontally with AlignmentDirectional.topCenter + constrained content, use AppPageBody for shell pages that fit its single scroll. Do not place vertical Expanded/Flexible or unconstrained scrollable directly inside its unbounded-height child. Do not nest AppPageBody twice.
- FormPageTemplate currently supplies separate header/body scroll and full-width Save; don't claim it applies AppPageBody caps. Do not implement an ad hoc competing frame in each screen; record gap or extend shared Core. For a justified narrow content group use the existing token constraints, not raw dimensions.
- List content scrolls as a whole; header/toolbar/stats/data in engine. Preserve fixed footer for dialog forms, avoid nested scroll for tables. Use actual width to switch views, not device class alone.

## Fit field width to content (semantic width API)

Use [AppFieldWidth](../../lib/app/core/presentation/design_system/responsive/engine/app_enums/app_field_width.dart) and the fixed (not scaled) AppComponentSize tokens. Explicit widths clamp to the real available pane, and unknown/unspecified widths occupy the whole row inside FormFieldRow. Old field calls with no width retain their current layout outside the row.

| Field content | Type and cap |
|---|---|
| Percentage, 2–3 digit number | AppFieldWidth.extraSmall (fieldExtraSmallWidth, 96) |
| Code, date, amount, currency | AppFieldWidth.small (fieldSmallWidth, 160) |
| Name, ordinary picker/text | AppFieldWidth.medium (fieldMediumWidth, 280) |
| Long description, notes, long address | AppFieldWidth.full (available row) |

- AppTextField (including numeric/decimal input), AppDatePickerField and CoreEntityPickerField accept optional fieldWidth. Use FormFieldConstraint(fieldWidth: …, child: …) for other controls. Prefer medium/full if localized label, date clear button, currency formatting, validation or accessibility needs more space.
- Keep numeric and code direction and Money parsing unchanged; AppTextFieldStyle still owns field padding/height. Do not use component height as field width.

## Form rows and sections

- [FormFieldRow](../../lib/app/core/presentation/widgets/form_layout/form_field_row.dart) accepts up to four children. On phones (including landscape) or panes below the Core tablet breakpoint, stack one per line. On wider panes Wrap preserves each child's semantic width; full fields span the row; overflow wraps to another run, with smMd between fields and runs.
- [FormSection](../../lib/app/core/presentation/widgets/form_layout/form_section.dart) accepts optional AppKey title and description, plus children. Header uses AppText, gap sm; field rows use smMd. Parent separates sibling sections with mdLg, AppCard owns its own md padding; do not double either.
- A field in a row can be explicitly short or full. Preserve focus order and RTL/LTR; do not reverse data order manually. No field-level width changes are imposed on existing screens.
- Example (controller and translated labels belong to the feature):

```dart
FormSection(
  title: sectionTitleKey,
  children: [
    FormFieldRow(
      children: [
        AppTextField(
          controller: name,
          labelKey: nameKey,
          fieldWidth: AppFieldWidth.medium,
        ),
        AppTextField(
          controller: code,
          labelKey: codeKey,
          fieldWidth: AppFieldWidth.small,
        ),
      ],
    ),
  ],
)
```

For a group containing multiple FormSections, put a context.ui.spacing.gap(AppSpacing.mdLg) between them. Use a meaningful feature-owned translated title.

## Buttons

| Role | Existing AppButton configuration |
|---|---|
| Primary Save/Add/Finish | variant primary, default medium, short AppKey label |
| Secondary Cancel/Back | outlined (or secondary for supporting filled action) |
| Destructive | danger in confirmation; AppRowActions destructive row action |
| Low emphasis | text |
| Row controls | AppRowActions / AppIconButton tooltip, not large text buttons |

- AppButton defaults expand:false and medium; default size maps to AppComponentSize.hitArea (44/48/52); small maps to small and large to large. Do not default everything to large or expand:true. Use small only if dense and accessible.
- Shared AppFormDialog footer has cancel then save in logical order, aligned at directional end on tablet/desktop; in RTL cancel appears to the right of save, LTR to the left. Phone uses two Expanded buttons with sm gap; allow only this or documented mobile need. Keep footer fixed while body scrolls; busy disables both.
- Do not stretch a row/cart/card via CrossAxisAlignment.stretch around individual content-sized buttons. Use Wrap/Align/Row(mainAxisSize: min); FormPageTemplate currently sets expand:true for Save, record debt instead of inventing a new footer.
- No raw Material buttons or old template slots for new work; use [AGENTS map](../../AGENTS.md).

## Common mistake → correct

| Wrong | Correct |
|---|---|
| SizedBox(height: 12), EdgeInsets.all(16), raw Colors | context.ui.spacing / padding / theme |
| AppCard + identical surrounding inner padding | AppCard default padding.md once |
| Every field expands across a 1200-wide desktop | FormSection + FormFieldRow + fieldWidth |
| Row with three Expanded fields on phone | FormFieldRow stacks on phone, wraps on wider panes |
| Full-width Add/Save everywhere | content-width AppButton, fixed directional footer |
| List with AppDataView in feature-owned Column + Expanded | CrudListScreen and engine single page scroll |
| No gap between settings cards | md sibling gap; titled group mdLg |
| Per-screen workaround for missing form layout | log confirmed [Core gap](core_gaps.md), extend Core first |

## Visual checklist before delivery

- [ ] Phone (including narrow pane/280–360), tablet, desktop and landscape; test actual content width, no overflow/truncation, touch and text scaling.
- [ ] RTL and LTR, Arabic and English, light/dark, keyboard navigation; numbers/dates readable.
- [ ] Loading, error/retry, empty and filtered no-results; no jump, stuck scroll or clipped footer.
- [ ] Labels, long values, validation errors, disabled/busy buttons; width, spacing and alignment match policy.
- [ ] Check the visual source of repeated deviations: if missing centralized layout API, log it in Core gaps, do not patch screens individually. Record any unperformed visual check.
