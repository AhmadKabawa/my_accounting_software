# B2 — forward-only migration
Test project: **test vaude store with claude**. Existing impact audit: [work-panel-last-purchase-impact.md](work-panel-last-purchase-impact.md).

Decision: migration 41 replaces only the three clauses that write last_purchase_cost in set_variant_cost. Existing set_model_cost and set_variants_cost delegate to this function. Do not execute migration 37, which would rewrite legacy rows. No changes to product_variants or variant_costs schema and no change to posting, average accounting cost, currency conversion, audit or journal logic.

Before/after expectation: all existing last_purchase_cost values remain identical at deployment; subsequent manual cost updates change only accounting average; newly inserted rows have unknown last purchase until actual purchase. Pricing with average basis unchanged by this separation; last-purchase basis continues to read the last actual/stored value rather than the manual edit. Historic misclassified values remain explicitly deferred (the earlier audit found 41 of 43 would be nulled by backfill). The rollback regression SQL checks variant and model writes on a product without positive inventory. Full pricing/report regression remains NOT_VERIFIED.

B6 conflict: migration 13 adds last_purchase_cost_at to variant_costs, forbidden by the latest explicit schema constraint; migration 14 replaces retired rule resolvers, conflicting with current pricing architecture. Do not execute them as written; migration 38 itself depends on the forbidden column. MARKET_COST_AVAILABLE remains off pending a compatible, independently verified design.

Pre-deployment read-only snapshot: 43 rows, 43 non-null; ordered ID/value checksum `d9741e2c4b46c7933acf19b1faa4b197`.

Applied migration 41 to test only. Rollback test passed for both single-variant and model writers. Post-deployment and post-test snapshot: 43 rows, 43 non-null; identical ordered checksum `d9741e2c4b46c7933acf19b1faa4b197`.
