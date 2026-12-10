# AppEntityPicker responsive overflow — diagnosis and final experiment

## Status

- Diagnosis recorded before the final code experiment.
- Baseline implementation is already present in `vscode` through PR [#129](https://github.com/AhmadKabawa/my_accounting_software/pull/129), merge commit `8e1846bf53cc0afb036647ae66432007b4f52bab`.
- The responsive layout change in that PR reserves a minimum body region, makes the filters/selection area scrollable, and lets the results body consume the remaining height.
- This report does not claim that the later diagnostic scenario is fixed.

## Observed failures

The diagnostic captures supplied for the query-reset/reopen scenario show multiple layout frames rather than one stable measurement:

| Frame | Panel height | Preferred height | Filters section | Results body |
|---|---:|---:|---:|---:|
| 1 | 269.9 | 247.1 | — | — |
| 2 | 205.0 | 247.1 | — | — |
| 3 | 205.0 | 370.6 | 107.6 | 0 |
| 4 | 328.6 | 370.6 | 107.6 | 104 |
| 5 | 328.6 | 414.6 | 155.6 | 56 |
| 6 | 372.6 | 414.6 | 155.6 | 100 |

A separate quick-add / tablet / multi-selection capture shows the initial frame with a 269.9px panel, 202px selection section, 65px footer and 0px body; after preferred-height reset, the captured layout reports a 110px overflow.

These are frame-level observations from the supplied diagnostics. They establish that the panel's allocated height and its subsequently reported preferred height can differ across consecutive frames, and that the body can temporarily receive zero height. They do not, by themselves, prove which callback or state transition is the sole cause.

## Likely cause

The overlay panel height is derived from `_panelPreferredHeight`. The initial estimate in `_initialPanelPreferredHeight` is calculated before the panel's internal layout reports its measured preferred height. The panel later reports a value from `preferredHeight(all)` through a post-frame callback. That creates a two-stage sizing sequence:

1. The overlay opens using an initial estimate.
2. The panel builds and reports its fuller preferred-height estimate.
3. The parent updates the overlay height on a later frame.

The initial estimate does not account for the expanded filter content or the quick-add row. The panel's later estimate includes filters, selected chips and quick-add, but filter-chip wrapping depends on the available width and text scale. Consequently the estimate can change after the first layout. When the available space above/below the anchor is smaller than the panel's chrome plus the reserved body minimum, a minimum body height cannot be guaranteed by the inner `Expanded` alone.

The multi-selection case adds another pressure point: the selection chips and filters share a scrollable top region, while the results body and optional quick-add row need usable space below it.

## Existing mitigation in vscode

PR #129 introduced:

- A body minimum based on `AppComponentSize.medium`, doubled when quick-add is visible.
- A scrollable top region for filters and multi-selection chips.
- A single expanded results body below that region.
- A test asserting that the results list receives all remaining body space when filters are absent.
- A short-tablet test covering expanded filters, multi-selection, larger text scale and quick-add.

This is a meaningful structural fix, but the supplied diagnostics exercise the transition between initial and measured preferred heights and the constrained-space edge case more directly than the existing steady-state tests.

## Final experiment proposal

The final experiment should target the sizing transition, not weaken the existing geometry assertions:

1. Make the initial preferred-height estimate include the same visible structural sections that the panel can render at first open (including quick-add and any already-expanded filter/selection content that is retained).
2. Avoid reporting a smaller preferred height while the panel is still in the initial sizing transition; verify whether a monotonic initial-to-measured height update removes the zero-height body frame without forcing the panel permanently to its maximum height.
3. Keep the top region scrollable and preserve a minimum usable results area whenever the physical space available to the overlay can accommodate the panel chrome, footer and body minimum.
4. If neither side of the anchor has enough physical space, explicitly treat that as a constrained-viewport case rather than asserting an impossible body minimum. The panel must remain clipped/scroll-safe and must not throw a RenderFlex overflow.
5. Add a regression test that repeats open → query → close/reset → reopen with expanded filters, multi-selection and quick-add at the diagnostic short-tablet constraints. Assert no framework exception/overflow on every pump frame, that the quick-add row remains reachable, and that the list receives the expected minimum height whenever the outer panel has enough room.
6. Retain the existing no-filter full-body test and the short-tablet filter/chip hit-test test.

## Acceptance criteria

- No RenderFlex overflow or other framework exception during the full open/query/reset/reopen frame sequence.
- The quick-add row is visible and hit-testable when the query matches.
- The results list is at least one medium component row high when the outer panel has enough space for its chrome, footer and body minimum.
- When filters and selection are absent, the list consumes all remaining body height.
- Existing 42-test baseline reported by the user remains green; full targeted test file and analyzer/CI must be re-run on the final experiment commit.
- Analyzer info-level lints must be reported accurately; a successful `flutter analyze` exit with info diagnostics is not described as zero issues.

## Verification boundary

The user reported that on `ba0efd24b19067a965335ecaa43729a938353d70`, the complete `app_entity_picker_test.dart` file passed (42 tests), while `flutter analyze` completed with 124 info-level diagnostics and no reported errors/warnings. Those local results apply to that SHA only.

GitHub Actions on the current `vscode` HEAD `8e1846bf53cc0afb036647ae66432007b4f52bab` has successful push run [48183927823](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/48183927823) and successful pull-request run [48183275329](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/48183275329). This confirms the merged baseline CI, not the proposed final experiment.

No Supabase schema or data changes are involved.
