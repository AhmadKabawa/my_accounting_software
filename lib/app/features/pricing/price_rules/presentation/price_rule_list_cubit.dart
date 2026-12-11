import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_result.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule_query.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/price_rule_list_effect.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_failures.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';

class PriceRuleListCubit extends PagedListCubit<PriceRule, PriceRuleQuery, PriceRuleMutatedEffect> {
  PriceRuleListCubit({required PricingRepository repository, required super.flashMessages})
      : _repository = repository,
        super(initialQuery: const PriceRuleQuery(page: AppConfig.defaultPage, pageSize: AppConfig.defaultPageSize));
  final PricingRepository _repository;

  @override
  Future<Either<Failure, PagedResult<PriceRule>>> fetch(PriceRuleQuery query) => _repository.getPriceRules(query);
  @override
  Future<Either<Failure, Unit>> deleteItem(PriceRule item) => _repository.deletePriceRule(item.id);
  @override
  AppKey get deletedMessageKey => PricingKeys.deleteRule;
  @override
  PriceRuleMutatedEffect buildMutationEffect(PagedMutationKind kind) => PriceRuleMutatedEffect.fromPaged(kind);

  Future<void> setMethod(PriceRuleMethodFilter value) => applyQueryAndLoad(state.query.copyWith(method: value, page: 1));
  Future<void> setCostBasis(PriceRuleCostBasisFilter value) => applyQueryAndLoad(state.query.copyWith(costBasis: value, page: 1));
  Future<void> setScope(PriceRuleScopeFilter value) => applyQueryAndLoad(state.query.copyWith(scope: value, page: 1));
  Future<void> setStatus(PriceRuleStatusFilter value) => applyQueryAndLoad(state.query.copyWith(status: value, page: 1));
  Future<void> setPriceList(int? id, String? name) => applyQueryAndLoad(
    state.query.copyWith(priceListId: id, priceListName: name,
      clearPriceList: id == null, clearTargetCurrency: id != null, page: 1),
  );
  Future<void> setTargetCurrency(int? id, String? code) => applyQueryAndLoad(
    state.query.copyWith(targetCurrencyId: id, targetCurrencyCode: code,
      clearTargetCurrency: id == null, clearPriceList: id != null, page: 1),
  );
  Future<void> setSort(String field, bool ascending) =>
      applyQueryAndLoad(state.query.copyWith(sort: field, ascending: ascending, page: 1));

  Future<Either<Failure, Unit>> setActive(PriceRule item, bool active) async {
    if (active) {
      final draft = PriceRuleDraft(
        name: item.name, code: item.code, calculationMethod: item.calculationMethod,
        percentage: item.percentage, costBasis: item.costBasis, priority: item.priority,
        isActive: true, productTypeId: item.productTypeId, categoryId: item.categoryId,
        brandId: item.brandId, productId: item.productId, priceListId: item.priceListId,
        targetCurrencyId: item.targetCurrencyId,
      );
      final check = await _repository.hasActiveRuleConflict(excludingId: item.id, draft: draft);
      final failure = check.fold<Failure?>((error) => error,
        (conflict) => conflict ? const PricingRuleConflictFailure() : null);
      if (failure != null) {
        return runMutation(() async => Left(failure),
          kind: PagedMutationKind.statusChanged, successMessage: PricingKeys.isActive,
          flashFailure: true, rowId: item.id);
      }
    }
    return runMutation(() => _repository.setPriceRuleActive(item.id, active),
      kind: PagedMutationKind.statusChanged, successMessage: PricingKeys.isActive,
      flashFailure: true, rowId: item.id);
  }

  Future<Either<Failure, Unit>> deleteRule(PriceRule item) => delete(item);
  Future<void> onSaved({required bool isNew}) => reloadAfterMutation(
    isNew ? PagedMutationKind.created : PagedMutationKind.updated,
  );
}
