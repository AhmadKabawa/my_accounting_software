# ORG-02 — Screen Design Brief

Base: `feat/pos-drawer-financial-movements` at `6401edfea`. Scope: S05 setup and S14 access to assigned terminals. ORG-03 price-list assignment and ADM-01 account administration are separate work.

| Surface | Contract |
|---|---|
| `/org/pos-terminals` | Branch-scoped CRUD list through `CrudListScreen`, `CrudListConfig` and `AppTabs`. Name, globally unique code, cashbox, default bank account, default warehouse and status. Name/code search and ordering; authorized active/inactive counts from the server. |
| `?tab=cashiers` | Select a branch terminal. The paged roster has employee name, username where known, the assignment, default status and action eligibility. Search and sort by employee or username. Counts filter assigned, unassigned and employees without an account. Assignment operations persist `users.id`. |
| `/org/pos-terminals/new` | `WizardScaffold` for cashbox → terminal → optional initial cashier. An existing active branch cashbox is chosen with Core picker and the Finance cashboxes contract. A single final RPC writes the terminal and initial assignment atomically. Back preserves the draft; no persisted draft or skippable structural steps. |
| Edit | `EntityEditor`, the shared terminal fields, and branch scope. Active sellable warehouse in the branch, an eligible branch cashbox and optional branch/shared bank. Older missing references are shown as unavailable. |
| Actions | Add, edit, deactivate/reactivate, assign, remove and set default. Use shared confirm dialogs, busy rows and translated field/action errors. Selection for bulk, duplicate, hard delete, grid, images and export have no role in this flow. |
| States | Initial loading, error/retry, no matching rows, empty branch, terminal selection required and denied/scope missing. The picker can retain an existing value while its options are loading. |

Desktop shows the available columns and row actions. A narrow viewport uses the Core card representation with the same data and actions. The shared forms use a directional field order, focus traversal and a single body scroll. Validate Arabic RTL, English LTR, text scaling, touch and keyboard with the existing tokens. No balances or rates are part of this screen.

The route and RPCs require `pos.manage` and an operable branch. `org_pos_cashiers` returns the narrow roster projection and retains the normal users/employee table boundaries. Terminal and assignment guards coordinate with opening on the terminal row; default changes serialize per user. `self_access_guard` stays active. Price-list links are a deployment prerequisite for ordinary cashier sales and are tracked in ORG-03.

[Pending migration and operational notes](../backend/ORG_POS_TERMINALS.md).
