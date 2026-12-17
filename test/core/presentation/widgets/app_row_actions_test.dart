import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import '../../../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('no row actions render an empty slot', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(body: AppRowActions()),
      ),
    );
    expect(find.byType(AppIconButton), findsNothing);
    expect(find.byTooltip('More actions'), findsNothing);
    expect(find.byType(SizedBox), findsWidgets);
  });

  testWidgets('one row action is a single icon button', (tester) async {
    var edited = 0;
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: AppRowActions(
            primary: [
              AppRowAction(
                icon: AppIcons.edit,
                labelKey: CatalogUiKeys.retry,
                onPressed: () => edited++,
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.byType(AppIconButton), findsOneWidget);
    expect(find.byTooltip('Retry'), findsOneWidget);
    await tester.tap(find.byType(AppIconButton));
    expect(edited, 1);
  });

  testWidgets('two or more row actions collapse into one overflow menu', (tester) async {
    var restored = 0;
    AppRowAction action(AppIconData icon, AppKey label, VoidCallback run) =>
        AppRowAction(icon: icon, labelKey: label, onPressed: run);
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: AppRowActions(
            primary: [
              action(AppIcons.edit, CatalogUiKeys.retry, () {}),
            ],
            overflow: [
              action(AppIcons.restore, CatalogUiKeys.apply, () => restored++),
            ],
          ),
        ),
      ),
    );
    expect(find.byType(AppIconButton), findsNothing);
    expect(find.byTooltip('More actions'), findsOneWidget);
    await tester.tap(find.byTooltip('More actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(restored, 1);
  });

  testWidgets(
    'disabled icon actions expose the reason to tooltip and semantics',
    (tester) async {
      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: AppRowActions(
              primary: [
                AppRowAction(
                  icon: AppIcons.delete,
                  labelKey: CatalogUiKeys.retry,
                  onPressed: null,
                  disabledReasonKey: CommonKeys.deleteBlockedInUse,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.byTooltip(CommonKeys.deleteBlockedInUse.en), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          '${CatalogUiKeys.retry.en}: ${CommonKeys.deleteBlockedInUse.en}',
        ),
        findsOneWidget,
      );
    },
  );
}
