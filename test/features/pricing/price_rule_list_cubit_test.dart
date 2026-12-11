import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule_query.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/price_rule_list_cubit.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';

class _Repository implements PricingRepository {
  PriceRuleQuery? lastQuery;
  @override
  Future<Either<Failure, PagedResult<PriceRule>>> getPriceRules(PriceRuleQuery query) async {
    lastQuery = query;
    return Right(PagedResult<PriceRule>(items: const [], totalCount: 0, currentPage: query.page, totalPages: 0));
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('scope and price-list filters are sent to the server', () async {
    final repository = _Repository();
    final cubit = PriceRuleListCubit(repository: repository, flashMessages: FlashMessages());
    await cubit.setScope(PriceRuleScopeFilter.product);
    await cubit.setPriceList(8, 'Wholesale');
    expect(repository.lastQuery?.scope, PriceRuleScopeFilter.product);
    expect(repository.lastQuery?.priceListId, 8);
    expect(repository.lastQuery?.page, 1);
    await cubit.setTargetCurrency(2, 'EUR');
    expect(repository.lastQuery?.targetCurrencyId, 2);
    expect(repository.lastQuery?.priceListId, isNull);
    await cubit.close();
  });
}
