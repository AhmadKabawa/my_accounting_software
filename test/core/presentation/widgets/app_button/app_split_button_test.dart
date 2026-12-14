import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_split_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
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
}
