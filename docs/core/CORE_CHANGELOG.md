# Core change log

Any new/changed/removed/deprecated Core API, shared behavior, layout/token or contract requires an entry **in the same change** as the implementation and affected documentation. Link to the actual source/tests and consumers; do not record planned components as existing. Review [Core map](../architecture/CORE_MAP.md), [usage](../architecture/CORE_USAGE.md), [test coverage](../architecture/CORE_TEST_COVERAGE.md) and the relevant [UI contract](../ui/screen_type_decision.md). Update only the relevant reference(s); explain why no doc update is needed if applicable.

## Entry template (one row per logical change)

| Date (YYYY-MM-DD) | Component/path | Type (new/change/remove/deprecate) | Reason | Affected screens/consumers | Doc update required? (Yes/No + links/reason) |
|---|---|---|---|---|---|
| YYYY-MM-DD | actual component | change | one-line reason | screen/routes | Yes — linked document(s) |

- [ ] Verify source and consumers before writing the log. Include migration/deprecation path and actual behavior.
- [ ] Update affected reference(s) and link them; documentation-only changes do not claim Core implementation changed.
- [ ] If shared behavior changes, add/update appropriate tests in that implementation task and state what verification was actually run.

## Log

No Core code changes recorded by the 2026-12-19 documentation policy update. Planned work belongs in [core_gaps.md](../ui/core_gaps.md), not this log.
