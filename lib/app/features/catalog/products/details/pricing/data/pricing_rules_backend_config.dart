/// Pricing-rule storage switch. Real API writes are intentionally disabled
/// until the backend exposes the complete multi-line/multi-target contract.
abstract final class PricingRulesBackendConfig {
  static const bool useFake = true;
}
