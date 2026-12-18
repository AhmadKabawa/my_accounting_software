import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule_query.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/price_rule_list_cubit.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/pricing_rule_v2.dart';

class _Repository implements PricingRepository {
  PriceRuleQuery? lastQuery;
  bool activationCalled = false;
  @override
  Future<Either<Failure, PagedResult<PriceRule>>> getPriceRules(
    PriceRuleQuery query,
  ) async {
    lastQuery = query;
    return Right(
      PagedResult<PriceRule>(
        items: const [],
        totalCount: 0,
        currentPage: query.page,
        totalPages: 0,
      ),
    );
  }

  @override
  Future<Either<Failure, List<PricingRulePriceList>>>
  getActivePricingRuleLists() async => const Right([]);

  @override
  Future<Either<Failure, Unit>> setPriceRuleActive(int id, bool active) async {
    activationCalled = true;
    return const Right(unit);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('supported price-list filter resets the server page', () async {
    final repository = _Repository();
    final cubit = PriceRuleListCubit(
      repository: repository,
      flashMessages: FlashMessages(),
    );
    await cubit.setPriceList(8, 'Wholesale');
    expect(repository.lastQuery?.priceListId, 8);
    expect(repository.lastQuery?.page, 1);
    await cubit.close();
  });

  test('activation delegates status transition to the backend RPC', () async {
    final repository = _Repository();
    final cubit = PriceRuleListCubit(
      repository: repository,
      flashMessages: FlashMessages(),
    );
    const item = PriceRule(
      id: 1,
      name: 'Rule',
      code: 'R1',
      calculationMethod: 'markup',
      percentage: '20',
      costBasis: 'last_purchase',
      priority: 3,
      isActive: false,
      productTypeId: 7,
      categoryId: null,
      brandId: null,
      productId: null,
      priceListId: 2,
      priceListName: 'Retail',
      targetCurrencyId: null,
      targetCurrencyCode: null,
      scopeLabels: ['Shirts'],
    );
    final result = await cubit.setActive(item, true);
    expect(result.isRight(), isTrue);
    expect(repository.activationCalled, isTrue);
    await cubit.close();
  });
}
