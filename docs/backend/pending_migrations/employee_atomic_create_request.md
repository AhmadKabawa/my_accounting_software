# Atomic employee and party creation

Pending backend work. The current client reconciles and compensates a new person when the employee insert fails. An uncertain result retains the party ID for retry.

- Propose a single authenticated RPC that creates an employee role and, if required, a person in the same transaction.
- Validate hr.view, hr.manage, parties.manage, parties.view, and the caller's operating scope for the chosen branch. Validate that an existing party is eligible before linking it.
- Use a caller-scoped idempotency key. A matching retry returns the same employee and party IDs. A conflicting payload returns a validation error.
- Add isolated tests for unauthorized and cross-branch attempts, existing-party links, duplicate requests and a failed employee insert. Rollback must remove the RPC and any objects introduced for idempotency.
