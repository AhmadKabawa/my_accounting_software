# Account administration UI

ADM-01, ADM-02 and ADM-03 use the mandatory CRUD, detail, wizard and settings templates. The three entries require an effective `users.manage` permission. N-08 remains an owner decision: whether AUDITOR may read ADM-03 (the current route keeps the effective users.manage gate; no role or permission grant is changed). The ADR for effective session permissions applies to route entry, refresh and actions.

| Route | Design |
| --- | --- |
| `/admin/users` | CRUD list, exact counts by status and server-side role, branch, status, name and username filters. Username and creation time are sortable. Cards and table share the same record identity. |
| `/admin/users/:id` | Detail template for identity, account state, roles and branches. Guarded activation, deactivation, reset and access editor. POS assignment opens the existing POS cashier tab where allowed. |
| `/admin/users/new` | Account, roles, branches and review, followed by a one-time result. Source links re-read the existing party and account state. Owner entry limits the selectable roles to MANAGER and SUPER_ADMIN. |
| `/admin/roles` | Read-first CRUD list with exact counts and server-side search and ordering by role name or code. |
| `/admin/roles/:id`, `/admin/roles/new` | Settings template with role identity, system-role badge and permission groups. Edit actions require a system administrator and protect the administrator's own roles. |

On 360 and 600 logical pixels the controls reflow and record cards carry the main identity and state. On 900 and 1200 the Core layout uses the available pane for tables or multi-column fields. Loading, denied or missing records, no results and conflict have distinct states and localized recovery actions.

Credential-bearing operations suppress request and response logging and automatic replay. A timeout keeps the create action unavailable while the administrator looks up the normalized username. Reset FLAG_UPDATE_FAILED reports the confirmed Auth password change separately from the failed post-change enforcement/session-revocation confirmation. The deployed reset function prepares enforcement before changing Auth and prepares again afterwards. The password is transient and the clipboard action is explicit.

Account and role policy changes use deployed atomic backend interfaces, verified by a read-only pg_proc metadata query in project mgtkjmkaydqrugvhplci on 2026-12-29:
- `admin_save_user_access(p_user_id uuid, p_expected jsonb, p_is_active boolean, p_role_ids bigint[], p_branches jsonb) -> jsonb`.
- `admin_save_role_policy(p_role_id bigint, p_expected jsonb, p_code text, p_name text, p_description text, p_is_active boolean, p_permission_ids bigint[]) -> jsonb`.
- The expected JSON contains the original values and sorted role/permission IDs and branch grants (by branch_id). S59 direct UPDATE and S03 direct INSERT/DELETE are superseded by these RPCs; there are no direct table writes. A missing endpoint fails closed, and an unknown outcome or conflict requires a fresh snapshot. Route and widget tests use fakes. The tests do not exercise live authentication or data mutations.
