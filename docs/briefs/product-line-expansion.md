# CAT-10 — shared ProductLine, product index (stage 12)

Type: existing CRUD list, no new route; keep CrudListScreen/CrudDataSection, AppDataView table/cards/grid; details are subordinate read-only rows. Existing durable identity/status/brand/type/category/image, variant count. B9 aggregate only (price by allowed branch/list/currency, quantity by allowed branch/unit). ProductContext loads on expansion only. No raw SKU primary list, no eager variant request.

**Visual hierarchy:** identity/name and model, status, permitted measurement summary, explicit disclosure and existing action menu. Closed compact card at most two lines of metrics (overflow +N); no invisible cost requests. Expand adds clearly separated detail under its own row, with token sm gap and md section padding, no second vertical scrollbar. At 360/600 actual pane width controls card wrap; 900 uses cards/table per Core fit; 1200 table with full-width detail beneath selected row. No hardcoded color/size/duration. Directional alignment and standard touch targets.

| Capability | Decision |
|---|---|
| Count/stats/search/filters/sort/paging | Yes, existing server-driven index and active filters; cap rollup batch at 50 |
| Table/cards/grid | Yes, shared data view, same product identity |
| View switching/persistence | Yes, existing Core |
| Field visibility | Permission-specific; missing values unknown, not zero |
| Bulk selection/action | Existing copy only |
| Add | Existing wizard link |
| Duplicate/edit/delete/status mutation | No new list mutation |
| Row actions/details | Existing open/copy; explicit non-conflicting disclosure and task actions |
| Print/export | No changes |
| Loading/empty/error/retry/stale | Existing list states; inner detail lazy loading/error/retry/empty; aggregate failure does not hide identity |
| Read-only/branch | Readable authorized data only; no task without permission/capability |
| Identity/sections | Product name, model, status; collapsed measures and optional variant details |
| Navigation/breadcrumb | Existing route; overlays preserve list |
| Confirm/dirty | Existing task controller close protection; no direct mutations here |
| Mobile/RTL/theme/density | existing tokens; verify 360/600/900/1200 × direction × theme |
| Related usage/wizard/report fields | Not applicable; no extra unrequested data |

Core gap: AppDataTable/AppDataView did not expose a subrow content slot (checked table, pinned, cards, grid). Add a controlled lazy expansion contract allowing the feature to own stable row IDs and explicit toggle; Core renders subcontent below parent with tokens, never calls builder for closed rows. Selection and sorting remain parent-row only; pinned rows expand within horizontal content. Cards/grid expansion must remain in same record. No replacement list engine. Existing AppCollapsible is suitable for generic sections but wraps the header in its own gesture, which would conflict with table row selection and navigation.

Review (source only): the existing list frame, identity, status, sorting and filters remain; two measurement text lines, token spacing, explicit disclosure and lazy detailed identity. Core and line widget breakpoint/direction/theme tests authored; Flutter dependency resolution blocked execution and browser capture. Current B9 only exposes partitions/ranges, not color/size measurement groups or currency display metadata. No measured group facts invented. Scoped cost launches are available from expanded color groups and the row's existing action menu; the overlay is a sheet, not a docked list panel. The invoice/document adapter and per-variant measurement display remain pending.
