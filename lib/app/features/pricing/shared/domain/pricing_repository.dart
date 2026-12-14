import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_result.dart';
import 'package:accounting_software/app/features/pricing/price_lists/domain/price_list.dart';
import 'package:accounting_software/app/features/pricing/price_lists/domain/price_list_query.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule_query.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/pricing_rule_v2.dart';

class PricingLookupOption {
  const PricingLookupOption({required this.id, required this.label, this.code, this.isActive = true, this.roundingIncrement, this.decimalPlaces});
  final int id;
  final String label;
  final String? code;
  final bool isActive;
  final String? roundingIncrement;
  final int? decimalPlaces;
}

class PriceListDraft {
  const PriceListDraft({required this.name, required this.code, required this.currencyId, required this.priceType, required this.isActive});
  final String name, code, priceType;
  final int currencyId;
  final bool isActive;
}

class PriceRuleDraft {
  const PriceRuleDraft({
    required this.name, required this.code, required this.calculationMethod,
    required this.percentage, required this.costBasis, required this.priority,
    required this.isActive, required this.productTypeId, required this.categoryId,
    required this.brandId, required this.productId, required this.priceListId,
    required this.targetCurrencyId,
    this.tagId,
    this.isSystem = false,
    this.status = 'disabled',
    this.roundingIncrement,
    this.lineIsActive = true,
  });
  final String name, code, calculationMethod, percentage, costBasis;
  final int priority;
  final bool isActive;
  final int? productTypeId, categoryId, brandId, productId, priceListId, targetCurrencyId, tagId;
  final bool isSystem;
  final String status;
  final String? roundingIncrement;
  final bool lineIsActive;
}

abstract interface class PricingRepository {
  Future<Either<Failure, PagedResult<PriceList>>> getPriceLists(PriceListQuery query);
  Future<Either<Failure, PriceList>> savePriceList({int? id, required PriceListDraft draft});
  Future<Either<Failure, Unit>> setPriceListActive(int id, bool active);
  Future<Either<Failure, Unit>> setDefaultPriceList(int id);
  Future<Either<Failure, bool>> canChangePriceListCurrency(int id);
  Future<Either<Failure, PagedResult<PriceRule>>> getPriceRules(PriceRuleQuery query);
  Future<Either<Failure, PriceRule>> getPriceRuleDetail(int id);
  Future<Either<Failure, PriceRule>> savePriceRule({int? id, required PriceRuleDraft draft});
  Future<Either<Failure, Unit>> setPriceRuleActive(int id, bool active);
  Future<Either<Failure, Unit>> deletePriceRule(int id);
  Future<Either<Failure, List<PricingLookupOption>>> getLookup(String table, {String search = ''});
  Future<Either<Failure, PagedResult<PricingRuleSummary>>> listPricingRules({String? status, int? priceListId, String? search, int limit = 100, int offset = 0});
  Future<Either<Failure, PricingRule>> getPricingRule(int id);
  Future<Either<Failure, PricingRule>> savePricingRule(PricingRule rule);
  Future<Either<Failure, PricingRule>> setPricingRuleStatus(int id, String status);
  Future<Either<Failure, Unit>> deletePricingRuleV2(int id);
  Future<Either<Failure, List<PricingRulePriceList>>> getActivePricingRuleLists();
}
