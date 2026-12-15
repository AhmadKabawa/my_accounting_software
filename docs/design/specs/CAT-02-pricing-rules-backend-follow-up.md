# CAT-02 pricing rules backend follow-up

The product-details pricing-rules editor currently binds to `InMemoryPricingRulesRepository` through `PricingRulesBackendConfig.useFake = true`. This is intentional: the available backend contract does not yet expose the complete multi-line, multi-target write API required by the editor. Implement and verify the RPC/REST write contract in a separate backend task before switching the flag. No Supabase write or migration was performed by this UI task.

## Current UI integration notes

- The rules table and editor use `PricingRulesRepository`, with the fake repository as the DI default. Rule lines are represented independently per price list and the draft validator enforces one line per list.
- Category, product-type, brand and tag targets use the existing `LookupPickerField` / `LookupFieldSpecs` contract. The current `CatalogLookupKind` contract has no product kind, so product targets temporarily accept explicit product IDs and names. Add a product lookup kind and matching spec in the Core-owned picker layer before replacing that field; do not introduce a legacy dropdown for products.
- The current applicable-rule IDs are sourced from the existing product-pricing lookup contract; category/type/brand/tag applicability should be supplied by the future rules backend query rather than guessed in the UI.

- The editor preserves existing rule lines whose price-list IDs are not present in the current active-list lookup, rather than silently dropping them during edits. The backend list/get response should hydrate those list names and currency metadata.
