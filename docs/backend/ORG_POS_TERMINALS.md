# ORG-02 — POS administration contract

Applied on the test project; SQL tested, REST/JWT unverified. Migration `73_org_pos_terminals` adds explicit organization RPCs scoped to `pos.manage` and the caller's operable branch. It uses `pos_terminals` and `user_pos_terminals` for persistence and preserves the independent account administration path.

| RPC | Behavior |
|---|---|
| `org_pos_terminals` | Scoped search, stable name/code sort, page, exact total and active/inactive counts. Returns references and an open shift flag. |
| `org_pos_cashiers` | Scoped employee/account roster tied to a terminal. An absent terminal permits the setup picker's eligible-account query. Returns username and employee display name, assignment, default status and eligibility. |
| `org_pos_save_terminal` | Create via request UUID plus a single optional initial assignment, or edit a scoped terminal. Duplicate code is translated. |
| `org_pos_set_terminal_status` | Activate or deactivate with the terminal guard. |
| `org_pos_set_assignment` | Assign, remove, or atomically set the default on an existing eligible assignment. Removing a default leaves no explicit default; moving it across management scope is rejected. |

Only the POS administration RPCs expose the roster. The owner-scoped access snapshot still returns active assigned terminals, and the existing users.manage path keeps its scope. Branch-restricted policies cover direct POS-manager access to assignment rows. Hooks apply the open shift rule to direct writes as well as RPCs. Opening takes the same terminal lock before rechecking assignment and status. Management error details are stable keys for localized feedback.

The SQL verification file expects an existing active terminal with an eligible cashbox and sellable warehouse. It creates disposable role, user, terminal and shift rows in one transaction and ends in rollback. Test write/DDL execution requires authorization for the target. To exercise a parallel race on approved fixtures, hold an opened shift transaction in one connection and try deactivate or remove in another. After the opening transaction commits, the blocked mutation must fail. Reverse the order and verify the opener sees the change. Run the rollback artifact only on a target with migration 73 installed.

- [Migration](applied_migrations/2026-12-28/migrations/73_org_pos_terminals.sql)
- [Rollback](applied_migrations/2026-12-28/rollbacks/73_org_pos_terminals_rollback.sql)
- [Transaction tests](applied_migrations/2026-12-28/tests/73_org_pos_terminals_tests.sql)

List direction uses `p_desc` (not p_ascending). Error details: ORG_POS_OPEN_SHIFT, ORG_POS_CASHBOX, ORG_POS_WAREHOUSE, ORG_POS_BANK, ORG_POS_INELIGIBLE, ORG_POS_SELF, ORG_POS_DEFAULT_SCOPE, ORG_POS_DEFAULT_CONFLICT, ORG_POS_DUPLICATE_CODE.
