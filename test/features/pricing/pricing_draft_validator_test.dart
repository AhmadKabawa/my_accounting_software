import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_draft_validator.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';

void main() {
  test('price list requires name, code and currency', () {
    const draft = PriceListDraft(
      name: '',
      code: '',
      currencyId: 0,
      priceType: 'retail',
      isActive: true,
    );
    expect(
      PricingDraftValidator.priceList(draft).keys,
      containsAll(['name', 'code', 'currency']),
    );
  });
}
