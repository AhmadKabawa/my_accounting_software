# POS cashier actions and shift history

Reviewed by Hamoud on behalf of Ahmad. Any database execution requires Ahmad's approval.

## Phase one — cashier entry points

The existing composite-document workspace at `/pos/sale` keeps its `PosLayout`, sale controller, basket tabs, held-invoice control and fixed settlement action. The header's `AppDropdownMenu` contains the POS actions. On narrow widths the existing POS header reflows and the catalog retains its sheet. The existing scanner regains focus on return where the layout supports persistent focus. Checkout and close follow their existing permission and confirmation paths.

| Action | Contract and permission | Core and navigation |
| --- | --- | --- |
| Shift sales | `sales.view`. The existing server query receives fixed branch and session filters on the first request and after clearing optional filters. | Open the existing `/sales` engine with its invoices and returns tabs. Show branch and terminal context. |
| Return | `sales.view` to find a posted invoice in the shift's branch and `sales.return` with branch operation rights to post. The existing return RPC chooses the refund shift and validates its account. | Start the existing invoice list in search mode and open `/sales/:id/return` when a result is selected. |
| Add expense | `finance.expenses` and an operating branch. Server chooses the cash account and currency from the caller's current shift, and verifies the same context atomically at posting. | Finance launches `showExpenseEditor` through the composition root. Branch, account and currency stay visible and fixed. Confirm the amount and cash impact. Keep optional receipt attachment. On attachment failure after posting, retry attachment only. |
| Shift expenses | Authorized own shift and visible branch. Filter documents on the server by the owner and financial movement's shift. Return document rows and counts. | Read-only list with `CrudListScreen`, `CrudDataSection` and `PagedListCubit`. |

Keep the original checkout route match while opening sales pages. The return-to-checkout button restores it in one action. Preserve the return editor's dirty guard. The expense runs in the existing transaction dialog over checkout.

For read-only lists, use server counts, search, pagination, two sort keys and a stable ID tie-break. Sales retains invoice search, date/amount sorting and optional date/customer/cashier/payment filters. Shift expenses uses reference/category search, date/reference sorting and total/unreviewed counts. Use a table on wide panes and cards on narrow panes. Show loading, stale refresh error, retry, empty scope, filter misses and permission denial with the existing Core state widgets. Open related documents only when permitted. Selection, bulk changes, duplication, edit, delete, grids and standalone export add no value to this task. Existing invoice printing stays in sales history. The expense dialog uses the shared validation, busy, dirty and receipt behavior on a single scroll with fixed footer.

### Approved expense contract

Migration 72 attributes a normal posted expense to a matching open shift when it inserts the financial movement. If the shift closes before the finance post, the existing endpoint may still post the expense without a shift. The POS caller must fail the transaction in that case.

- `pos_expense_context(p_session bigint) -> jsonb` returns session and branch IDs, plus the chosen account and currency IDs and display labels, or a stable disabled reason. Require an authorized own open shift. Prefer a valid explicit account when the server already assigns one. Otherwise choose the sole eligible cash account, or the sole eligible base-currency cash account if there are several eligible accounts. Missing and ambiguous choices remain disabled.
- `pos_post_expense(p_session bigint,p_expense_id bigint) -> jsonb` checks the caller, operating branch and the draft's fixed account and currency under the posting transaction. Lock the expense and the requested shift consistently with the existing posting and closing flows. Call the existing posting routine and require the resulting financial movement to reference the same shift and account. Fail atomically if the check fails. A retry for an already posted expense linked to that same caller and shift returns the existing result. It does not post again. The response exposes no cash balance.
- `pos_my_shift_expenses(p_session bigint,p_search text,p_sort text,p_limit int,p_offset int) -> jsonb` returns `rows`, `total_count` and `unreviewed_count` for the caller's authorized shift. Rows carry the expense ID, reference, category, date, native amount as decimal text, currency and review status. No balance, expected cash or drawer totals are returned. S65 reads the posted expense via its linked financial movement.

## Phase two — shift index and detail

The `/pos/shifts` read-only index uses `v_pos_session_summary` metadata and server authorization scoped to the owner or a manager/accountant with branch access. Show cashier, terminal, opening and closing timestamps, status and invoice count. Search cashier or terminal, and filter opening date, cashier, terminal and status before paging. Sort by opening or closing time with the shift ID as a tie-break. Use server-sourced counts for the view.

The `/pos/shifts/:id` detail uses `DetailPageTemplate` and `AppPageSection` for identity, financial activity, reconciliations and authorized documents. Use a single reading column on the narrow pane and existing Core field reflow on desktop. Show explicit denied, missing, loading and retryable states. The details are read-only. Reuse the POS open sessions and reconciliation operations where the server authorizes them.

The history index uses a scoped server selector for each entity filter. Return totals in the closed projection include cash refunds bound to the shift by their refund-payment movements. The source invoice remains the authoritative place to find a customer-credit return. The baseline schema does not record the shift that created a customer-credit return. Use `pos_shift_balances` for privileged users viewing another person's open shift within their branch scope. A cashier's own open detail shows shift metadata only. The existing count flow displays the expected amount after the count is recorded. Closed details use `pos_closed_shift_detail(p_session bigint)` to read one authorized server projection containing `session`, `opening`, `receipts`, `returns`, `expenses`, `reconciliations` and `documents`. Carry native decimal strings and currency codes with the monetary fields. Apply document permissions to links. Use `Money` and the Core displays, with no client-derived cash balance, expected amount or exchange rate.

## Verification

Verify app entry and checkout restoration with an active basket, more than one tab and a held invoice. Exercise denied entry, dirty return and failure/retry independently of posting real data. Check the narrow and wide layouts, RTL/LTR, text scaling, keyboard focus, touch and applicable themes. Use the Core sizing and spacing contracts. Verify `dart format`, `flutter analyze`, `flutter test` and the full CI gate on the branch head. SQL tests are rollback-only files and require separate permission to execute.
