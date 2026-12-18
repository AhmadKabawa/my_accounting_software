import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/cubit/catalog_entity_picker_cubit.dart';

void main() {
  group('CatalogEntityPickerCubit', () {
    test(
      'stores bounded options and selected values without lookup kinds',
      () async {
        final cubit = CatalogEntityPickerCubit<int>(
          options: const [
            AppEntityOption<int>(value: 1, label: 'Cotton'),
            AppEntityOption<int>(value: 2, label: 'Wool'),
          ],
          selected: const {2},
        );

        expect(cubit.state.options.map((option) => option.value), [1, 2]);
        expect(cubit.state.selected, {2});
        await cubit.close();
      },
    );

    test('replaces options while retaining selected values', () async {
      final cubit = CatalogEntityPickerCubit<int>(
        options: const [AppEntityOption<int>(value: 1, label: 'Cotton')],
        selected: const {1},
      );

      cubit.replaceOptions(const [
        AppEntityOption<int>(value: 1, label: 'Cotton'),
        AppEntityOption<int>(value: 3, label: 'Linen'),
      ]);

      expect(cubit.state.options.map((option) => option.value), [1, 3]);
      expect(cubit.state.selected, {1});
      await cubit.close();
    });

    test(
      'updates selected values independently from the option source',
      () async {
        final cubit = CatalogEntityPickerCubit<int>(
          options: const [AppEntityOption<int>(value: 4, label: 'Silk')],
        );

        cubit.setSelected(const {4});

        expect(cubit.state.options.single.value, 4);
        expect(cubit.state.selected, {4});
        await cubit.close();
      },
    );
  });
}
