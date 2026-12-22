# WorkPanel — Screen Design Brief (approved CAT-09)

Embedded entity-detail task surface (and later `/catalog/products/:id/tasks/:module`). The legacy product hub remains its owning editor; scope and module data are typed feature inputs. Core accepts slots only and knows no product business objects. Existing AppDetailsPanel is reused for legacy panels rather than replaced in CRUD screens. Reviewer: owner via draft PR.

| Capability | Yes/No | Reason |
|---|---|---|
| Header count | Yes | ScopeSummary shows affected/total variants. |
| Statistics/KPIs | No | No invented metric; use context and module preview. |
| Search | Yes | LookupPickerCubit for colors/sizes in scope. |
| Filters / clear chips | Yes | Scoped picker, not AppChipSelect. |
| Sort | No | Scope choices follow approved order. |
| Paging / page-size | No | Maximum 500 variants per execution; explicit split beyond. |
| Table | Yes | Existing table remains in a flexible neighbor; matrix only when needed. |
| Cards | Yes | Identity and module form sections. |
| Grid | No | No navigable grid dataset. |
| View switching | Yes | Action/history view of the same scoped task. |
| Central field visibility | No | Module view/act is permission-driven, no setting. |
| Mode persistence | Yes | Per-user module panel width preference. |
| Selection | Yes | Explicit VariantScope; never auto-open from selection. |
| Bulk actions | Yes | Only atomic server-supported mutations with impact and reason. |
| Add / quick create | No | Task acts on an existing product. |
| Edit | Yes | Draft or immediate mode as declared by module. |
| Duplicate | No | Not entity creation. |
| Delete | No | No entity destruction. |
| Archive / activate / deactivate | Yes | Only status module with server contract. |
| Per-row actions | Yes | Open task on selected variant. |
| Export | No | Not relevant to editing. |
| Printing | Yes | One quick print command, existing template tab remains. |
| Empty without filters | Yes | No variants/cost: explicit empty with permitted next action. |
| No results | Yes | Empty scope disables action. |
| Loading | Yes | Context then module indicator. |
| Error / retry / stale | Yes | Preserve local changes and show failure; preview failure nonblocking. |
| Refresh | Yes | Reload module after action; invalidate context. |
| Branch/role access | Yes | Server scope and module view/act; no unauthorized request. |
| Currency/units | Yes | Money/AmountFormatter and authoritative currency. |
| Open detail | Yes | Task deeplink and invoice links. |
| Detail identity / status | Yes | Mandatory lightweight model identity. |
| Detail sections / tabs | Yes | Fixed header, scrolling form, fixed footer; no hub tabs on task route. |
| Related records / usage | Yes | Scoped recent activity, later purchase links. |
| Breadcrumb / back | Yes | Contextual route and explicit guarded close. |
| Confirmation + dirty | Yes | Panel-local dirty; close confirmation in footer. |
| Entity selection | Yes | Scope picker and permitted module references. |
| Responsive phone/tablet/desktop | Yes | 360 sheet; 600 narrow tablet sheet; 900 40% pane if content fits; 1200 docked Row. |
| RTL/LTR, language | Yes | Directional dock and AppKeys. |
| Theme/density/accessibility | Yes | AppCard/core text/button/badge and tokens; keyboard Escape, tooltip. |
| Report period/totals/drill-down | No | History scoped, no report calculations in panel. |
| Wizard progress/resume | No | One explicit task. |

Layout: section header → identity and scope → vertically scrollable form with token smMd field spacing → impact line separated by mdLg → pinned action bar (cancel/apply or close). Desktop: Row with child shrinking to remaining width; no overlay; compact/normal/wide and resize handle, maximize replaces content. Tablet: 40% only if both panes fit; otherwise modal. Phone: bounded sheet, selection action bar hidden while open. Legacy panels already own scrolling and local close callbacks, so the host constrains their height rather than nesting another scroll. Unsaved panels require explicit close (disable drag until clean), new clean panels can be dismissed. Read-only hides execute; errors keep inputs. Confirmation uses a single reusable footer. No new custom CRUD or lifecycle.

Verification: matrix 360/600/900/1200 × direction × theme; dock geometry test; no overlay; actual keyboard and visual capture separately. Backend capability default false until verified.
