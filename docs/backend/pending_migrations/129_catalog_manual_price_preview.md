# 129 Manual price preview for CAT-10

The read-only `preview_manual_variant_price` takes selected variants, an active price list, a positive amount and optional input currency. It requires the manual writer's existing `pricing.manage` permission. It computes one result per distinct variant, with current amount, proposed amount and difference in the list currency. Missing current price gives a null difference. It returns the evaluation timestamp so Flutter can distinguish a preview from the saved price.

The candidate uses the exact persisted amount precision, the existing PRICE conversion helper and server rounding. It does not change manual price writing or create prices. Flutter should display the server result on a matching selection and input, discard stale responses when they change and refresh after the actual save. A stale preview is not a guarantee of unchanged FX or rules.

On `mgtkjmkaydqrugvhplci`, the [fixture](129_catalog_manual_price_preview_tests.sql) checked same-currency rounding and mixed-currency conversion against the deployed resolver after a synthetic price was actually persisted in the outer rollback transaction. It checked no preview write, current amount and difference, duplicate target IDs, missing variant and lack of pricing permission. Exact [rollback](129_catalog_manual_price_preview_rollback.sql) also passed, with sentinel `CAT10_129_PREVIEW_AND_ROLLBACK_PASS`. Claims were simulated. No migration was registered.

Signed REST, actual Flutter preview/save alignment, concurrent price/FX changes and the remaining CAT‑10 cases need operational acceptance.
