import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_ui_status.dart';

void main() {
  test('normalizes the four known server states and preserves unknown', () {
    expect(PricingUiStatus.fromServer('OK'), PricingUiStatus.ok);
    expect(PricingUiStatus.fromServer('NO_RULE'), PricingUiStatus.noRule);
    expect(PricingUiStatus.fromServer('NO_COST'), PricingUiStatus.noCost);
    expect(PricingUiStatus.fromServer('NO_RATE'), PricingUiStatus.noRate);
    expect(PricingUiStatus.fromServer('unexpected'), PricingUiStatus.unknown);
    expect(PricingUiStatus.fromServer(null), PricingUiStatus.unknown);
  });
}
