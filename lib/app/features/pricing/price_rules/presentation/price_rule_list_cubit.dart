import 'dart:async';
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
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';

class PriceRuleListCubit
    extends PagedListCubit<PriceRule, PriceRuleQuery, PriceRuleMutatedEffect> {
  PriceRuleListCubit({
    required PricingRepository repository,
    required super.flashMessages,
  }) : _repository = repository,
       super(
         initialQuery: const PriceRuleQuery(
           page: AppConfig.defaultPage,
           pageSize: AppConfig.defaultPageSize,
         ),
       ) {
    _loadPriceListNames();
  }
  final PricingRepository _repository;
  Map<int, String> priceListNames = const {};
  Failure? priceListNamesFailure;

  Future<void> _loadPriceListNames() async {
    final result = await _repository.getActivePricingRuleLists();
    if (isClosed) return;
    result.fold(
      (failure) {
        priceListNamesFailure = failure;
        if (state.result != null) unawaited(refresh());
      },
      (lists) {
        priceListNames = {for (final item in lists) item.id: item.name};
        if (state.result != null) unawaited(refresh());
      },
    );
  }

  String priceListLabel(int id) => priceListNames[id] ?? id.toString();

  @override
  Future<Either<Failure, PagedResult<PriceRule>>> fetch(PriceRuleQuery query) =>
      _repository.getPriceRules(query);
  @override
  Future<Either<Failure, Unit>> deleteItem(PriceRule item) =>
      _repository.deletePriceRule(item.id);
  @override
  AppKey get deletedMessageKey => PricingKeys.deleteRule;
  @override
  PriceRuleMutatedEffect buildMutationEffect(PagedMutationKind kind) =>
      PriceRuleMutatedEffect.fromPaged(kind);

  Future<void> setSort(String? key, bool ascending) => applyQueryAndLoad(
    state.query.copyWith(
      sort: PriceRuleSort.values
          .where((value) => value.name == key)
          .firstOrNull,
      clearSort: key == null,
      ascending: ascending,
      page: 1,
    ),
  );

  Future<List<int?>> countByStatus(PriceRuleQuery query) => Future.wait([
    for (final status in [
      PriceRuleStatusFilter.draft,
      PriceRuleStatusFilter.active,
      PriceRuleStatusFilter.disabled,
    ])
      fetch(query.copyWith(status: status, page: 1, pageSize: 1)).then(
        (result) => result.fold(
          (_) => null,
          (page) => page.totalIsExact ? page.totalCount : null,
        ),
      ),
  ]);

  Future<void> setStatus(PriceRuleStatusFilter value) =>
      applyQueryAndLoad(state.query.copyWith(status: value, page: 1));

  Future<void> setPriceList(int? id, String? name) => applyQueryAndLoad(
    state.query.copyWith(
      priceListId: id,
      priceListName: name,
      clearPriceList: id == null,
      page: 1,
    ),
  );

  Future<Either<Failure, Unit>> setActive(PriceRule item, bool active) =>
      runMutation(
        () => _repository.setPriceRuleActive(item.id, active),
        kind: PagedMutationKind.statusChanged,
        successMessage: PricingKeys.isActive,
        flashFailure: true,
        rowId: item.id,
      );

  Future<Either<Failure, Unit>> deleteRule(PriceRule item) => delete(item);
  Future<void> onSaved({required bool isNew}) => reloadAfterMutation(
    isNew ? PagedMutationKind.created : PagedMutationKind.updated,
  );
}
