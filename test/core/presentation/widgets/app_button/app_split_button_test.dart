import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_split_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_menu/app_menu.dart';
import '../../../../helpers/localized_app.dart';
import '../../../../helpers/test_key.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('runs primary action and menu entry separately', (tester) async {
    var primaryTapped = 0;
    var secondaryTapped = 0;
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: AppSplitButton(
            labelKey: const TestKey('Add variant'),
            icon: AppIcons.add,
            menuTooltipKey: const TestKey('More add actions'),
            onPressed: () => primaryTapped++,
            entries: [
              AppMenuEntry(
                label: const TestKey('Add price'),
                description: const TestKey('Set a selling price'),
                icon: AppIcons.payment,
                onSelected: () => secondaryTapped++,
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.text('Add variant'));
    await tester.pumpAndSettle();
    expect(primaryTapped, 1);
    expect(secondaryTapped, 0);

    await tester.tap(find.byTooltip('More add actions'));
    await tester.pumpAndSettle();
    expect(find.text('Set a selling price'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is AppIcon && widget.icon == AppIcons.payment,
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Add price'));
    await tester.pumpAndSettle();
    expect(secondaryTapped, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('supports raw dynamic label in RTL', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.rtl,
        home: Scaffold(
          body: AppSplitButton.raw(
            'إكمال الأسعار (4)',
            menuTooltipKey: const TestKey('المزيد'),
            onPressed: () {},
            entries: const [],
          ),
        ),
      ),
    );

    expect(find.text('إكمال الأسعار (4)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'runs async and guarded menu actions without enabling disabled entries',
    (tester) async {
      var asyncTapped = 0;
      var guardedTapped = 0;
      var disabledTapped = 0;

      await tester.pumpWidget(
        buildTestApp(
          direction: TextDirection.ltr,
          home: Scaffold(
            body: AppSplitButton.raw(
              'Primary action',
              menuTooltipKey: const TestKey('More actions'),
              onPressed: () {},
              entries: [
                AppMenuEntry(
                  label: const TestKey('Async action'),
                  onSelected: () {},
                  onSelectedAsync: () async {
                    asyncTapped++;
                  },
                ),
                AppMenuEntry(
                  label: const TestKey('Guarded action'),
                  onSelected: () {},
                  onSelectedGuardedAsync: () async {
                    guardedTapped++;
                    return false;
                  },
                ),
                AppMenuEntry(
                  label: const TestKey('Disabled action'),
                  onSelected: () => disabledTapped++,
                  enabled: false,
                ),
              ],
            ),
          ),
        ),
      );

      await tester.tap(find.byTooltip('More actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Async action'));
      await tester.pumpAndSettle();
      expect(asyncTapped, 1);

      await tester.tap(find.byTooltip('More actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guarded action'));
      await tester.pumpAndSettle();
      expect(guardedTapped, 1);

      await tester.tap(find.byTooltip('More actions'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widgetList<PopupMenuItem<int>>(find.byType(PopupMenuItem<int>))
            .last
            .enabled,
        isFalse,
      );
      expect(disabledTapped, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('a split menu title accepts a localized dynamic value', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: AppSplitButton.raw(
            'Primary',
            onPressed: () {},
            menuTooltipKey: const TestKey('More'),
            entries: [
              AppMenuEntry(
                label: CatalogUiKeys.showingOf,
                labelArgs: const {'shown': '2', 'total': '8'},
                onSelected: () {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    expect(find.text('Showing 2 of 8'), findsOneWidget);
  });
}
