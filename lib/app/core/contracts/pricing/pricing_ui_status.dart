enum PricingUiStatus {
  ok,
  noRule,
  noCost,
  noRate,
  unknown;

  static PricingUiStatus fromServer(Object? value) =>
      switch ((value ?? '').toString().trim().toUpperCase()) {
        'OK' => PricingUiStatus.ok,
        'NO_RULE' => PricingUiStatus.noRule,
        'NO_COST' => PricingUiStatus.noCost,
        'NO_RATE' => PricingUiStatus.noRate,
        _ => PricingUiStatus.unknown,
      };
}
