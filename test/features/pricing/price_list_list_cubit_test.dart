import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/pricing/price_lists/domain/price_list.dart';
import 'package:accounting_software/app/features/pricing/price_lists/domain/price_list_query.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/price_list_list_cubit.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';

class _Repository implements PricingRepository {
  PriceListQuery? lastQuery;
  bool statusCalled = false;
  @override
  Future<Either<Failure, PagedResult<PriceList>>> getPriceLists(PriceListQuery query) async {
    lastQuery = query;
    return Right(PagedResult<PriceList>(items: const [], totalCount: 0, currentPage: query.page, totalPages: 0));
  }
  @override
  Future<Either<Failure, Unit>> setPriceListActive(int id, bool active) async {
    statusCalled = true;
    return const Right(unit);
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('type filter is sent to the server and resets pagination', () async {
    final repository = _Repository();
    final cubit = PriceListListCubit(repository: repository, flashMessages: FlashMessages());
    await cubit.setType(PriceListTypeFilter.wholesale);
    expect(repository.lastQuery?.type, PriceListTypeFilter.wholesale);
    expect(repository.lastQuery?.page, 1);
    await cubit.close();
  });

  test('default price list cannot be deactivated', () async {
    final repository = _Repository();
    final cubit = PriceListListCubit(repository: repository, flashMessages: FlashMessages());
    const item = PriceList(id: 1, name: 'Default', code: 'DEF', currencyId: 1,
      currencyCode: 'USD', currencyName: 'US Dollar', priceType: 'retail', isDefault: true, isActive: true);
    final result = await cubit.setActive(item, false);
    expect(result.isLeft(), isTrue);
    expect(repository.statusCalled, isFalse);
    await cubit.close();
  });
}
