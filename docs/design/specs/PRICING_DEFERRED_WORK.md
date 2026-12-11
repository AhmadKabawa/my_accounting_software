# Pricing Lists and Rules — Deferred Work and Merge Gates

This document records work intentionally not included in PR #164
(`feat/pricing-lists-rules-vscode` → `vscode`). The price-list and pricing-rule
screens, server-side list behavior, validation, permissions, tests, and CI fixes
are implemented. The items below remain open and must not be interpreted as
completed functionality.

## 1. Apply and verify the database migration

**Status:** Prepared in the repository; not applied to any target database.

**Artifact:** `docs/backend/pending_migrations/08_pricing_default_price_list.sql`
(and its companion SQL test file).

**Remaining work:** A database operator must review and apply the migration to
the intended deployment environment, then run the companion SQL checks and
verify the existing data satisfies the single-default constraint and RPC/
trigger behavior.

**When:** During the database deployment for this feature, before enabling the
new default-price-list action in that environment. Do not apply directly to
production without the normal review, backup, and deployment approval process.

**Merge gate:** Confirm the target environment and migration execution/validation
result before merging PR #164. The migration is deliberately pending; this PR
has not applied it to production.

## 2. Verify prerequisite P-1

**Status:** Not verified. Repository issue/PR lookup did not identify an
unambiguous P-1 item or prove that it has been merged into `vscode`.

**Remaining work:** The maintainer must provide the exact P-1 issue/PR/commit
reference, or confirm the prerequisite is already merged into `vscode`.
Then verify the required schema/API contract against the actual base branch.

**When:** Before merging PR #164. If P-1 is not yet merged, merge P-1 first,
then rebase/update this feature branch and rerun CI.

**Merge gate:** Do not merge this PR until P-1 is identified and confirmed
present in `vscode`.

## 3. Resolve CAT-04 reference

**Status:** The CAT-04 reference was not found in the repository material
inspected while implementing this work; its authoritative acceptance criteria
could not be verified.

**Remaining work:** The maintainer/product owner should provide the canonical
CAT-04 document or issue. Compare its requirements with the implemented
price-list/rule behavior and record any required changes.

**When:** Before declaring full specification sign-off. If CAT-04 introduces
additional requirements, implement them in a follow-up PR (or update this PR
before merge if they are required for this release).

**Merge gate:** This is a specification traceability gap, not a known failing
CI check. Obtain explicit product-owner acceptance or the canonical reference
before treating CAT-04 compliance as verified.

## 4. Currency exchange-rate entry screen

**Status:** Not implemented and intentionally outside the current PR scope.
The current work does not provide a screen to create or maintain exchange rates.
The documented display convention is `1 USD = N SYP`; this is not an exchange-
rate management workflow.

**Remaining work:** If exchange-rate entry/maintenance is required, define its
permissions, data source, effective dates, validation, audit behavior, and
screen/API requirements, then implement and test it as a separate feature.

**When:** A separate planned iteration, after the product owner confirms that
exchange-rate management belongs in this application and supplies the expected
workflow. It is not part of PR #164 and should not block merging the price-list
and pricing-rule UI unless the release explicitly requires it.

## 5. Confirmed resolver limitations reflected in the UI

The implementation follows the verified current `resolve_price` behavior:
priority is ascending (smaller value wins) before scope specificity; a
price-list association does not break a priority tie; a selected rule without
cost does not fall through to another rule; `target_currency_id` is not used
by the resolver; and rounding uses `rounding_increment` or
`decimal_places`, not `rounding_method`.

These are documented behavior constraints, not unfinished UI tasks. Any change
to them requires a separate backend contract change and corresponding tests.

## Merge readiness checklist

- [ ] P-1 exact reference supplied and prerequisite confirmed in `vscode`.
- [ ] Migration reviewed, applied to the intended environment, and SQL checks
      passed; deployment evidence recorded by the operator.
- [ ] CAT-04 canonical reference supplied and product-owner acceptance recorded,
      or resulting follow-up work explicitly agreed.
- [ ] Latest PR head CI remains green after any prerequisite/base update.

PR #164 remains the delivery vehicle for the implemented price-list and pricing
rules UI. The migration and prerequisite checks above are deployment/integration
gates; exchange-rate entry is separate follow-up scope.
