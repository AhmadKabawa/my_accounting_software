# Atomic employee and party creation

Applied on test via [91](../migrations/91_employee_atomic_create.sql); SQL tested, REST/JWT unverified. One caller-scoped request UUID per creation, reused with identical normalized payload on retry.

- Propose a single authenticated RPC that creates an employee role and, if required, a person in the same transaction.
- Validate hr.view, hr.manage, parties.view, parties.manage only for a new party, and the caller's operating scope for the chosen branch. Validate that an existing party is eligible before linking it.
- Use a caller-scoped idempotency key. A matching retry returns the same employee and party IDs. A conflicting payload returns a validation error.
- Add isolated tests for unauthorized and cross-branch attempts, existing-party links, duplicate requests and a failed employee insert. Rollback not available.
