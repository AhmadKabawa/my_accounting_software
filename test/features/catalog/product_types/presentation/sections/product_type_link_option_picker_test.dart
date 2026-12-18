import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_link_option.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/sections/product_type_link_option_picker.dart';

import '../../../../../helpers/localized_app.dart';

void main() {
  setUp(() => useTranslations(const Locale('en')));

  testWidgets(
    'shows the selected gender in the clearable single-select field',
    (tester) async {
      await tester.pumpWidget(
        buildTestApp(
          direction: TextDirection.ltr,
          home: Scaffold(
            body: ProductTypeLinkOptionPicker(
              options: const [
                ProductTypeLinkOption(
                  id: 7,
                  name: 'Men',
                  code: 'MEN',
                  isActive: true,
                ),
              ],
              label: ProductTypesKeys.gender,
              enabled: true,
              selected: const [7],
              clearable: true,
              onSelectionChanged: (_) {},
            ),
          ),
        ),
      );

      final pickerFinder = find.byWidgetPredicate(
        (widget) => widget is AppEntityPicker<int>,
      );
      expect(pickerFinder, findsOneWidget);
      final picker = tester.widget<AppEntityPicker<int>>(pickerFinder);
      expect(picker.selectionMode, AppEntitySelectionMode.single);
      expect(picker.selected, [7]);
      expect(picker.clearable, isTrue);
      expect(find.text('Men'), findsOneWidget);
    },
  );
}
