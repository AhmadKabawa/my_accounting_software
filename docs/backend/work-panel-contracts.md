# CAT-09 WorkPanel requests B1–B8

Target: **test vaude store with claude**, mgtkjmkaydqrugvhplci. SQL artifacts are tracked, never applied from Flutter. A capability starts unavailable until an authorized successful endpoint check; do not assume presence from a migration file.

| ID | Input / output | Server permission and errors | Artifact / current status |
|---|---|---|---|
| B1 | `set_variants_cost(p_variant_ids bigint[],p_cost numeric,p_currency bigint,p_reason text)` → `{batch_id uuid,affected_count int}`; max 500, dedupe, one product, whole transaction | costs.manage; ERP16 access; ERP22 invalid IDs/currency/reason; ERP08 period; ERP15 rate; existing journal errors propagate | `32_work_panel_atomic_cost_batch.sql`; deployed on test; runtime checks pending |
| B2 | Existing cost setters update average only; latest posted purchase derived exactly, no posted purchase → null | costs.manage and existing posting controls; no new public RPC | `34` diff, `37` guarded proposed patch; **blocked** by price/report verification; see impact report. |
| B3 | Nullable `batch_id uuid`, `scope_json jsonb`, legacy rows remain unchanged; inserts record explicit variant IDs and inferred semantic scope | Cost writer only, no direct mutation of immutable adjustment log | `32` adds columns to cost, price, stock; cost grouping first; pricing/stock writers not yet instrumented |
| B4 | `get_product_context(p_product bigint)` → identity, one primary image URL, colors/sizes and variant counts/IDs, optional cost and price-list summaries | any of catalog.view/manage, inventory.view/adjust, purchasing.view/create, sales.view, costs.view, pricing.manage; ERP16/22; FX failure omits price summary | `31_work_panel_product_context.sql`; deployed on test; authenticated grant verified |
| B5 | `get_product_activity(p_product bigint,p_modules text[],p_variant_ids bigint[],p_from timestamptz,p_to timestamptz)` → grouped module event, scope, actor, date, old/new, reason | identity permission; cost data strictly costs.view; date upper bound exclusive; unauthorized modules omitted | `33_work_panel_product_activity.sql` cost module first; deployment blocked by security review; other module handlers require tested writers |
| B6 | Existing `set_variants_market_cost`, `get_product_market_costs`, `get_variant_market_cost_history`; independent observational cost | existing costs.view/manage; ERP16/22/15; non-accounting event, never journal | 13 data model + `38` current-resolver adaptation (not old 14); absent live; pricing alerts & B2 still need verification |
| B7 | New `catalog.view`; role grants to existing active WAREHOUSE/PURCHASER/ACCOUNTANT/CASHIER/AUDITOR/MANAGER/SUPER_ADMIN | read identity only, no manage | `30_work_panel_catalog_view.sql`; deployed on test with explicit authorization; all seven role grants verified |
| B8 | `get_allowed_price_lists(p_branch bigint,p_terminal bigint,p_customer bigint)` → list identity/currency/default/suggested | authenticated; server filters active unmerged lists and terminal/user assignment; ERP16 | Already exists on named test schema; `35` contract check; client integration pending |

## Dependency and verification

The proposed [product-details context overload](reference_migrations/43_product_details_rollup_context.sql)
adds `p_rollup_branch` to the B4 request for the product header. It returns B4
plus B9 price, inventory and average-cost partitions with each partition's
variant IDs. Existing callers keep the one-argument RPC. The overload is a
test-project artifact and has not been applied.

[RPC 44](reference_migrations/44_product_cost_page.sql) pages products before
requesting their average and last-purchase cost partitions from B9. It accepts
literal product/SKU search, currency, latest-change ordering, offset and a
maximum limit of 50. It returns the exact product count and variant IDs for
each partition. It remains pending on the test project.

[RPC 46](reference_migrations/46_resumable_product_quick_setup.sql) finishes the
initial setup of an existing product draft. It checks the full saved variant
scope, the selected branch and list, and calls the existing bulk price and
cost writers in one transaction. A private receipt makes a lost response
recoverable without writing the price or cost a second time.

[RPC 45](reference_migrations/45_cost_batch_scope_names.sql) extends the existing
cost-batch scope JSON with product, color and size names inside the authorized
page. It preserves the signature, grants, branch filtering, counts and cursor.

- B7 then B4, B1 (B3 schema must precede inserting batch metadata), B5. B2 and B6 held until regression evidence. Do not apply 14 as written: live `erp.pick_price_rule` is the single winner selector and legacy header columns are retired; adapted 38 preserves it. `erp.price_alerts` also consumes the last-purchase basis and must be compared before B6 activation.
- `36_work_panel_contract_tests.sql`: rollback-only expected success, unauthenticated denial, missing ID all-or-none, batch grouping and closed period. Full role-scoped REST/JWT, rollback after a *later* variant fails inside posting, concurrent purchases and financial journal comparison still NOT_VERIFIED. No production changes.
- `catalog.view` must join KnownPermissionCodes before using it. Existing database has six invoice-read permissions and branch check super-admin or user branch access; RLS conceals rows absent or inaccessible. Nested supplier/party relations can be null, not mandatory, and `detailSelect` has no cost table.
- No separate stock or price-log contract assumed. Current schema uses `variant_prices`, `stock_movements` and `audit_logs`; only confirmed scoped server writers may populate group metadata. Do not expose raw audit JSON; do not load unpermitted units.
