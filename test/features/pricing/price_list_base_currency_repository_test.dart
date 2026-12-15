import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/pricing/shared/data/pricing_remote_data_source.dart';
import 'package:accounting_software/app/features/pricing/shared/data/pricing_repository_impl.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';

class _Remote implements PricingRemoteDataSource {
  Map<String, dynamic>? savedBody;

  @override
  Future<ApiResult<PricingListRow>> savePriceList({
    int? id,
    required Map<String, dynamic> body,
  }) async {
    savedBody = body;
    return ApiSuccess(PricingListRow({
      'id': 5,
      'name': body['name'],
      'code': body['code'],
      'currency_id': body['currency_id'],
      'price_type': body['price_type'],
      'is_default': false,
      'is_active': body['is_active'],
      'currencies': {'code': 'USD', 'name': 'US Dollar'},
    }));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('price-list save sends the base currency id from the fixed form field', () async {
    final remote = _Remote();
    final repository = PricingRepositoryImpl(remote);

    final result = await repository.savePriceList(
      draft: const PriceListDraft(
        name: 'Retail',
        code: 'RTL',
        currencyId: 1,
        priceType: 'retail',
        isActive: true,
      ),
    );

    expect(result.isRight(), isTrue);
    expect(remote.savedBody, containsPair('currency_id', 1));
  });
}
