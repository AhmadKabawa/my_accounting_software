import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';

abstract final class PricingDraftValidator {
  static Map<String, AppKey> priceList(PriceListDraft draft) {
    final errors = <String, AppKey>{};
    if (draft.name.trim().isEmpty) errors['name'] = PricingKeys.required;
    if (draft.name.length > 100) errors['name'] = PricingKeys.required;
    if (draft.code.trim().isEmpty || draft.code.length > 50) errors['code'] = PricingKeys.required;
    if (draft.currencyId <= 0) errors['currency'] = PricingKeys.required;
    if (!const ['retail','wholesale','special'].contains(draft.priceType)) errors['type'] = PricingKeys.required;
    return errors;
  }

  static Map<String, AppKey> priceRule(PriceRuleDraft draft) {
    final errors = <String, AppKey>{};
    if (draft.name.trim().isEmpty || draft.name.length > 150) errors['name'] = PricingKeys.required;
    if (draft.code.trim().isEmpty || draft.code.length > 50) errors['code'] = PricingKeys.required;
    final percentage = double.tryParse(draft.percentage.trim());
    if (percentage == null || percentage < 0 ||
        (draft.calculationMethod == 'margin' && percentage >= 100) ||
        !const ['markup','margin'].contains(draft.calculationMethod)) {
      errors['percentage'] = PricingKeys.percentageInvalid;
    }
    if (!const ['last_purchase','average'].contains(draft.costBasis)) {
      errors['costBasis'] = PricingKeys.required;
    }
    if (draft.isActive && !draft.isSystem && draft.priceListId == null) {
      errors['priceList'] = PricingKeys.required;
    }
    if (draft.isActive && !draft.isSystem &&
        draft.productTypeId == null && draft.categoryId == null &&
        draft.brandId == null && draft.productId == null && draft.tagId == null) {
      errors['scope'] = PricingKeys.noScopeTarget;
    }
    return errors;
  }
}
