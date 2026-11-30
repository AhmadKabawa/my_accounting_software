import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/products/data/datasources/catalog_lookup_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import '../../../support/fake_catalog_api_client.dart';

void main() {
  for (final kind in CatalogLookupKind.values) {
    test(
      'loads active ${kind.name} lookup values from its own table',
      () async {
        final api = FakeCatalogApiClient()
          ..rows = [
            {'id': 12, 'name': 'Swimwear'},
          ];
        final result = await CatalogLookupRemoteDataSourceImpl(
          api,
        ).getLookup(kind);

        expect(result, isA<ApiSuccess<List<CatalogLookup>>>());
        if (result case ApiSuccess<List<CatalogLookup>>(:final data)) {
          expect(data, const [CatalogLookup(id: 12, name: 'Swimwear')]);
        } else {
          fail('Expected a successful lookup result');
        }
        expect(api.lastRequest.path, '/rest/v1/${kind.table}');
        expect(api.lastRequest.query['select'], 'id,name');
        expect(api.lastRequest.query['is_active'], 'eq.true');
        expect(api.lastRequest.query['order'], 'name.asc');
      },
    );
  }

  test('rejects malformed lookup rows instead of inventing labels', () async {
    final api = FakeCatalogApiClient()
      ..rows = [
        {'id': 'not-an-id', 'name': null},
      ];
    await expectLater(
      CatalogLookupRemoteDataSourceImpl(
        api,
      ).getLookup(CatalogLookupKind.brands),
      throwsA(isA<FormatException>()),
    );
  });
}
