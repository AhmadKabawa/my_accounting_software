# CAT-10 — section 21 preflight (2026-12-22)

Base: `feat/print-template-editor-completion` at `498ef9ac0bc2e30f0417a0fd5cc639da06780e8b`. [Baseline Flutter CI](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/51192455499): completed successfully. No pre-existing failures reported. Print paths remain owned by the base branch. Historical specification: [CAT-10](../design/specs/CAT-10_product_line_rollup.md).

| 21 | Current evidence | Disposition |
|---|---|---|
| 1 | CostsHistoryQuery has target/date only; history does not group batch | Stage 14 |
| 2 | costs_list_config uses CostEntry variant rows | Stage 14, not old design |
| 3 | ProductActivityRemote exists; no UI consumer; RPC absent | capability gate until B5 audited |
| 4 | Product quick actions route to tasks | Stage 12 |
| 5 | PurchaseInvoiceReadView has cost action; draft cubit exists, no standalone editor page | Stage 13; preserve print |
| 6 | ProductTaskLauncher exposes openCost only; sheet non-dismissible | generalize in stage 12 |
| 7 | products_di registers price/quantity; cost via composition root; no barcode/status/unit | stage 16 |
| 8 | No actual screenshot evidence | NOT_VERIFIED, run responsive matrix and web when available |
| 9 | Live test schema checked below | backend prerequisites |
| 10 | AppConfig flags default off; pilot ACCOUNTANT | keep off until acceptance and runtime validation |

## Backend read-only audit

Named project **test vaude store with claude** (mgtkjmkaydqrugvhplci), not production.
- 30: catalog.view exists. 31: get_product_context(bigint) exists.
- 32: set_variants_cost(bigint[],numeric,bigint,text) exists and all six batch_id/scope_json columns present. Price/stock causal writers still require verification.
- 33: get_product_activity absent. Prior security hold remains; audit branch scope before exposing.
- 34: aggregate rerun, 43 populated before, 2 after, 41 changed and 41 would become null; see [consumer audit](../backend/work-panel-last-purchase-impact.md).
- 35: get_allowed_price_lists(bigint,bigint,bigint) exists. 36: prior rollback-only tests not re-run at preflight.
- 37: B2 unsafe until effective-price and report regression complete; no writes.
- 38: variant_market_costs and erp.resolve_pricing_cost absent; cannot deploy dependent resolver. Do not change product_variants or variant_costs schema.
- Checked source consumers of last_purchase_cost: CostEntry, CostsQuery, costs data source, ProductPricingModel, product summary and pricing SQL; price resolver and alerts need before/after regression. No data correction or enabling flags.

## NOT_VERIFIED
- B5 access rules and branch scope, B2 report/pricing regression, B6 market source.
- CI only at initial and final stage per owner; no CI gate between changes.
- UI screenshots and live role checks not established.

## Stage 11 test-project deployment
- B9 `39_product_line_rollups.sql` applied only to named test project after rollback-only SQL contract passed; re-ran the rollback-only test against deployed function successfully.
- Client flag remains off, since live Flutter request budget, actual JWT roles and visual verification remain pending. Existing product list page-size option 100 is split into two aggregate calls; stage 12 must cap the page option at 50 without changing other screens.
