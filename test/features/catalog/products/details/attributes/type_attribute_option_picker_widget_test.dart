import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/widgets/catalog_entity_picker_field.dart';
import '../../../../../helpers/localized_app.dart';
import '../../../../../helpers/screen_matrix.dart';

const _options = <AppEntityOption<int>>[
  AppEntityOption<int>(value: 1, label: 'Cotton'),
  AppEntityOption<int>(value: 2, label: 'Linen'),
  AppEntityOption<int>(value: 3, label: 'Wool'),
];

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  for (final width in [390.0, 768.0, 1366.0]) {
    for (final direction in [TextDirection.ltr, TextDirection.rtl]) {
      for (final dark in [false, true]) {
        testWidgets(
          'option picker renders at $width $direction dark=$dark',
          (tester) async {
            await pumpScreenMatrix(
              tester,
              width: width,
              direction: direction,
              dark: dark,
              home: Scaffold(
                body: Padding(
                  padding: const EdgeInsets.all(16),
                  child: CatalogEntityPickerCubitField<int>(
                    options: _options,
                    selected: const [1],
                    label: 'Fabric',
                    onChanged: (_) {},
                  ),
                ),
              ),
            );

            expect(
              find.byType(CatalogEntityPickerCubitField<int>),
              findsOneWidget,
            );
            expect(find.text('Fabric'), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }

  testWidgets('required option has no clear-selection action', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: CatalogEntityPickerCubitField<int>(
            options: _options,
            selected: const [1],
            label: 'Required fabric',
            isRequired: true,
            clearable: false,
            onChanged: (_) {},
          ),
        ),
      ),
    );

    final pickerContext = tester.element(
      find.byType(AppEntityPicker<int>),
    );
    expect(
      find.byTooltip(
        CatalogUiKeys.clearSelection.tr(context: pickerContext),
      ),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('read-only option does not open its list', (tester) async {
    setScreenSize(tester, const Size(390, 844));
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: CatalogEntityPickerCubitField<int>(
            options: _options,
            selected: const [1],
            label: 'Read only fabric',
            enabled: true,
            readOnly: true,
            onChanged: (_) {},
          ),
        ),
      ),
    );

    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('app-entity-picker-panel')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('long option list remains scrollable in the picker panel', (
    tester,
  ) async {
    setScreenSize(tester, const Size(390, 844));
    final options = List<AppEntityOption<int>>.generate(
      30,
      (index) => AppEntityOption<int>(
        value: index + 1,
        label: 'Option ${index + 1}',
      ),
    );
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: CatalogEntityPickerCubitField<int>(
            options: options,
            selected: const [],
            label: 'Long option list',
            onChanged: (_) {},
          ),
        ),
      ),
    );

    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();

    final panel = find.byKey(
      const ValueKey<String>('app-entity-picker-panel'),
    );
    expect(panel, findsOneWidget);
    final target = find.text('Option 30');
    final optionList = find.byType(ListView).last;
    expect(optionList, findsOneWidget);
    for (var attempt = 0; attempt < 8 && target.evaluate().isEmpty; attempt++) {
      await tester.drag(optionList, const Offset(0, -350));
      await tester.pumpAndSettle();
    }
    expect(target, findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
