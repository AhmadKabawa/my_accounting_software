import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_state.dart';

void main() {
  test(
    'feature-owned lookup snapshot is available without a repository',
    () async {
      final cubit = LookupPickerCubit.fromItems(
        kind: CatalogLookupKind.colors,
        items: const [
          CatalogLookup(id: 1, name: 'Black', code: 'BLK'),
          CatalogLookup(id: 2, name: 'Red', code: 'RED'),
        ],
        selectedIds: {1},
      );
      addTearDown(cubit.close);

      await cubit.load();

      expect(cubit.state.status, LookupPickerStatus.content);
      expect(cubit.state.items, hasLength(2));
      expect(
        cubit.resolve(1),
        const CatalogLookup(id: 1, name: 'Black', code: 'BLK'),
      );
      expect(cubit.state.selectedIds, {1});
    },
  );

  test(
    'local lookup refresh preserves selection and updates known values',
    () async {
      final cubit = LookupPickerCubit.fromItems(
        kind: CatalogLookupKind.colors,
        items: const [CatalogLookup(id: 1, name: 'Black')],
        selectedIds: {1},
      );
      addTearDown(cubit.close);

      cubit.replaceLocalItems(
        const [
          CatalogLookup(id: 1, name: 'Jet black', code: 'JET'),
          CatalogLookup(id: 2, name: 'Red', code: 'RED'),
        ],
      );

      expect(cubit.state.items, hasLength(2));
      expect(cubit.state.selectedIds, {1});
      expect(
        cubit.resolve(1),
        const CatalogLookup(id: 1, name: 'Jet black', code: 'JET'),
      );
      expect(
        cubit.resolve(2),
        const CatalogLookup(id: 2, name: 'Red', code: 'RED'),
      );
    },
  );
}
