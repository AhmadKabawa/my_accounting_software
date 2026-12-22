import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/data/product_print_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/data/product_print_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/domain/product_print_selection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';

final class _MockApi extends Mock implements IApiClient {}

final class _Remote implements ProductPrintRemoteDataSource {
  final batches = <List<int>>[];
  final requestedPriceLists = <List<int>>[];
  final requestedBranches = <int?>[];
  final requestedCurrencies = <List<int>>[];

  @override
  Future<ApiResult<Map<String, Object?>>> load({
    required List<int> variantIds,
    required List<int> priceListIds,
    required List<int> currencyIds,
    int? branchId,
  }) async {
    batches.add(variantIds);
    requestedPriceLists.add(priceListIds);
    requestedCurrencies.add(currencyIds);
    requestedBranches.add(branchId);
    return const ApiSuccess(<String, Object?>{});
  }
}

void main() {
  test(
    'RPC falls back only when the branch-aware signature is missing',
    () async {
      const endpoint = AppEndpoint('/rest/v1/rpc/get_product_print_data');
      for (final failure in [
        ApiException.notFound(errorCode: 'PGRST202'),
        ApiException.erp(errorCode: 'ERP16'),
        ApiException.badRequest(
          errorCode: '42883',
          serverMessage: 'function erp.other() does not exist',
        ),
      ]) {
        final api = _MockApi();
        final calls = <Map<String, Object?>>[];
        when(
          () => api.post<Map<String, Object?>>(
            endpoint,
            data: any(named: 'data'),
            fromJson: any(named: 'fromJson'),
            requiresAuth: true,
          ),
        ).thenAnswer((invocation) async {
          final body = invocation.namedArguments[#data] as Map<String, Object?>;
          calls.add(body);
          return body.containsKey('p_branch')
              ? ApiFailure(failure)
              : const ApiSuccess(<String, Object?>{});
        });
        final result = await ProductPrintRemoteDataSourceImpl(api).load(
          variantIds: [1],
          priceListIds: [2],
          currencyIds: [3],
          branchId: 7,
        );
        expect(calls.first['p_branch'], 7);
        if (failure.errorCode == 'PGRST202') {
          expect(calls, hasLength(2));
          expect(calls.last.containsKey('p_branch'), isFalse);
          expect(result, isA<ApiSuccess<Map<String, Object?>>>());
        } else {
          expect(calls, hasLength(1));
          expect(result, isA<ApiFailure<Map<String, Object?>>>());
        }
      }
    },
  );

  test(
    'variant ids are deduplicated and split into batches of at most 500',
    () async {
      final remote = _Remote();
      final repository = ProductPrintRepositoryImpl(remote);
      final ids = [...List.generate(501, (index) => index + 1), 1, 2];

      final result = await repository.load(
        variantIds: ids,
        selection: ProductPrintSelection(branchId: 7),
      );

      expect(result.isRight(), isTrue);
      expect(remote.requestedBranches, [7, 7]);
      expect(remote.batches.map((batch) => batch.length), [500, 1]);
      expect(remote.batches.expand((batch) => batch).toSet().length, 501);
    },
  );

  test('selection enforces the five price-list and four currency limits', () {
    final selection = ProductPrintSelection(
      priceListIds: [1, 2, 3, 4, 5, 6],
      currencyIds: [10, 20, 30, 40, 50],
    );
    expect(selection.priceListIds, [1, 2, 3, 4, 5]);
    expect(selection.currencyIds, [10, 20, 30, 40]);
  });

  test('withoutPrices removes every price identifier', () {
    final selection = ProductPrintSelection(
      priceListIds: [1, 2],
      currencyIds: [10, 20],
    ).withoutPrices();
    expect(selection.priceListIds, isEmpty);
    expect(selection.currencyIds, isEmpty);
  });
}
