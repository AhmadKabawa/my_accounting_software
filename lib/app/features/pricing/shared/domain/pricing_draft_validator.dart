import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_failure_keys.dart';

abstract final class PricingDraftValidator {
  static Map<String, AppKey> priceList(PriceListDraft draft) {
    final errors = <String, AppKey>{};
    if (draft.name.trim().isEmpty) errors['name'] = PricingFailureKeys.required;
    if (draft.name.length > 100) errors['name'] = PricingFailureKeys.required;
    if (draft.code.trim().isEmpty || draft.code.length > 50)
      errors['code'] = PricingFailureKeys.required;
    if (draft.currencyId <= 0) errors['currency'] = PricingFailureKeys.required;
    if (!const ['retail', 'wholesale', 'special'].contains(draft.priceType))
      errors['type'] = PricingFailureKeys.required;
    return errors;
  }
}
