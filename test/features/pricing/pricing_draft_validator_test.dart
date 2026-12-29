import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_draft_validator.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_failure_keys.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_failures.dart';
import 'package:accounting_software/app/localization/key_registry.dart';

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

  test('required validation keys keep the original identity for every field', () {
    final errors = PricingDraftValidator.priceList(PriceListDraft(
      name: List.filled(101, 'a').join(),
      code: List.filled(51, 'x').join(),
      currencyId: -1,
      priceType: 'invalid',
      isActive: true,
    ));
    expect(errors.keys, unorderedEquals(['name', 'code', 'currency', 'type']));
    for (final key in errors.values) {
      expect(key, same(PricingFailureKeys.required));
      expect(key.key, 'pricing.required');
    }
    for (final type in ['retail', 'wholesale', 'special']) {
      expect(PricingDraftValidator.priceList(PriceListDraft(
        name: 'Valid list',
        code: 'VALID',
        currencyId: 1,
        priceType: type,
        isActive: true,
      )), isEmpty);
    }
  });

  test('pricing failures preserve keys and reference field information', () {
    expect(const PricingDuplicateFailure().messageKey,
        same(PricingFailureKeys.duplicate));
    const reference = PricingReferenceFailure('currency');
    expect(reference.field, 'currency');
    expect(const PricingReferenceFailure().field, 'scope');
    expect(reference.messageKey, same(PricingFailureKeys.reference));
    expect(const PricingRuleConflictFailure().messageKey,
        same(PricingFailureKeys.conflictWarning));
  });

  test('domain-owned texts have one registry entry with unchanged ids and translations', () {
    const expected = {
      PricingFailureKeys.required: (
        'pricing.required',
        'هذا الحقل مطلوب',
        'This field is required',
      ),
      PricingFailureKeys.duplicate: (
        'pricing.duplicate',
        'هذا الرمز مستخدم بالفعل',
        'This code is already in use',
      ),
      PricingFailureKeys.reference: (
        'pricing.reference',
        'تعذر حفظ الارتباط؛ تحقق من القيمة المختارة',
        'The selected reference could not be saved',
      ),
      PricingFailureKeys.conflictWarning: (
        'pricing.conflictWarning',
        'توجد قاعدة فعّالة أخرى بنفس النطاق والقائمة والأولوية',
        'Another active rule has the same scope, list and priority',
      ),
    };
    for (final entry in expected.entries) {
      final key = entry.key;
      expect((key.key, key.ar, key.en), entry.value);
      expect(allKeys.where((item) => item.key == key.key).single, same(key));
    }
  });
}
