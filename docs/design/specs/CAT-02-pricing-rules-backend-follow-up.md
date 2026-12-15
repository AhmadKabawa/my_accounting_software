# CAT-02 pricing rules backend follow-up

The product-details pricing-rules editor currently binds to `InMemoryPricingRulesRepository` through `PricingRulesBackendConfig.useFake = true`. This is intentional: the available backend contract does not yet expose the complete multi-line, multi-target write API required by the editor. Implement and verify the RPC/REST write contract in a separate backend task before switching the flag. No Supabase write or migration was performed by this UI task.
