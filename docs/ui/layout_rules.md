# Layout rules — Core tokens, content width and responsive fields

Read [DESIGN_SYSTEM](../architecture/DESIGN_SYSTEM.md) and the actual [responsive engine](../../lib/app/core/presentation/design_system/responsive/engine/) before choosing layout. Do not create a local spacing or size system. All values below are existing token baselines (mobile/tablet/desktop), not literal values to paste into Features; resolve through context.ui or token.of(context), which may scale.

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
| Entity details / documents / hierarchy / report | AppPageBody same caps, reduce narrow child form groups; no second scroll around it. Detail panel has AppComponentSize.detailsPanelWidth (360 all). |
| Dialog form | showAppFormDialog uses AppComponentSize.formDialogWidth (480/600/720; phone sheet uses available width). |
| Single-column full-page form / settings / wizard | Use centered content within existing cap; adopt formDialogWidth (480/600/720) as the form content policy via existing token, constrained by available width. Not yet enforced by FormPageTemplate; shared frame change is a gap. |
| Dashboard | DashboardTemplate exists (cards grid). Require shared AppPageBody-equivalent cap in future Core; its current grid has own scrolling and no max-content wrapper. Do not nest a GridView with unbounded height. |

- Center horizontally with AlignmentDirectional.topCenter + constrained content, use AppPageBody for shell pages that fit its single scroll. Do not place vertical Expanded/Flexible or unconstrained scrollable directly inside its unbounded-height child. Do not nest AppPageBody twice.
- FormPageTemplate currently supplies separate header/body scroll and full-width Save; don't claim it applies AppPageBody caps. Do not implement an ad hoc competing frame in each screen; record gap or extend shared Core. For a justified narrow content group use the existing token constraints, not raw dimensions.
- List content scrolls as a whole; header/toolbar/stats/data in engine. Preserve fixed footer for dialog forms, avoid nested scroll for tables. Use actual width to switch views, not device class alone.

## Fit field width to content (policy using existing sizes)

No semantic field-width set exists yet. Use existing AppComponentSize widths as interim caps (resolved through context.ui.size.width); these are recommendations reusing actual tokens, **not** a new field API. Clamp to available width and allow enough room for localized labels, validation and touch target. Where these widths cannot work, request semantic tokens in Core rather than a magic number or forced full width.

| Field content | Preferred max width token M/T/D baseline |
|---|---|
| Percentage, small integer (with suffix if needed) | pageSizeControlWidth 88/96/104; move to compactContentMinWidth if label/error cannot fit |
| Short numeric count / short code | compactContentMinWidth 180/180/180 |
| Date / currency / amount / longer code | filterControlWidth 200/260/260; expand only if actual formatted value requires |
| Name / ordinary text / entity picker label | searchFieldWidth 320/360/420 |
| Long description / notes | available section width up to form content max (formDialogWidth); multiline |
| Long address / compound reference | available remaining meaningful section width, capped as above |

- Keep numeric/code input direction semantically correct (often LTR inside RTL), no clipped decimal/currency sign. Use AppDatePickerField and Money formatting contracts; no hand-built fixed-size field.
- AppTextFieldStyle owns height/padding/density; field width is different from height. No use of AppComponentSize.medium (height) as arbitrary text-field width. On phone accessible touch targets remain constrained by Core density rules.

## Form rows and sections

- One column on phone/narrow pane; at wider actual widths group two or three short related controls (e.g., code + status, quantity + unit + percentage) into one responsive row. Never force two names/long fields into one narrow row.
- Measure available width via LayoutBuilder, sum preferred bounded field widths + smMd per gap; place 2/3 in Wrap/Row only when all fit, otherwise wrap to next line. Use Wrap with runSpacing=smMd and directional alignment; no hard-coded column breakpoint in a feature. Respect error text wrapping and reading order. Use natural-width short fields even when one column; expand only long description or if mobile accessibility requires.
- Each section has AppText/appropriate AppTextType title + children. Reuse AppCard only for grouping; avoid nested padding. Existing Core has no semantic responsive form-row or titled form-section component; standardize in future Core, not a new local layout engine.
- Preserve focus order and RTL/LTR; never reverse the data order manually when directionality handles it.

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
| Every field expands across a 1200-wide desktop | cap form and field by type, wrap short fields |
| Row with three Expanded fields on phone | one column, responsive wrap when widths fit |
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
