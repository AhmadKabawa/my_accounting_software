import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/bulk_result.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/state_management/list_selection_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_bulk_action_bar/bulk_action_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_bulk_action_bar/bulk_result_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import '../../../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));
  testWidgets('shows selected count and clears selection without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var cleared = false;
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: BulkActionBar(
            selectedCount: 12,
            actions: const [],
            onClear: () => cleared = true,
          ),
        ),
      ),
    );
    expect(find.text('12 selected'), findsOneWidget);
    expect(find.byType(AppIconButton), findsOneWidget);
    expect(find.byType(AppButton), findsNothing);
    await tester.tap(find.byTooltip(CatalogUiKeys.finishSelection.en));
    expect(cleared, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows hidden selected count when filters hide selected rows', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: BulkActionBar(
            selectedCount: 6,
            hiddenSelectedCount: 2,
            actions: const [],
            onClear: () {},
          ),
        ),
      ),
    );

    expect(find.text('6 selected (2 hidden)'), findsOneWidget);
  });


  testWidgets('supports a feature-specific deselect label', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: BulkActionBar(
            selectedCount: 2,
            actions: const [],
            onClear: () {},
            clearLabelKey: CommonKeys.cancel,
          ),
        ),
      ),
    );

    expect(find.text(CommonKeys.cancel.en), findsOneWidget);
  });

  testWidgets('shows page selection controls with zero selected rows', (
    tester,
  ) async {
    var selectedPage = false;
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: BulkActionBar(
            selectedCount: 0,
            actions: const [],
            onClear: () {},
            pageSelectionState: PageSelectionState.none,
            onSelectPage: (value) => selectedPage = value,
          ),
        ),
      ),
    );

    expect(find.text('0 selected'), findsOneWidget);
    expect(find.byType(Checkbox), findsOneWidget);
    await tester.tap(find.byType(Checkbox));
    expect(selectedPage, isTrue);
  });

  testWidgets(
    'bulk delete summarizes skipped rows and collapses their reasons',
    (tester) async {
      late BuildContext context;
      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: Builder(
              builder: (value) {
                context = value;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );

      final dialog = BulkResultDialog.show(
        context,
        BulkResult<String>(
          successCount: 2,
          failures: [
            BulkFailure(
              item: 'Coat',
              reason: const ValidationFailure(
                messageKey: CommonKeys.deleteBlockedInUse,
              ),
            ),
          ],
        ),
        itemLabel: (item) => item,
        isDelete: true,
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Deleted 2; skipped 1 because they are in use.'),
        findsOneWidget,
      );
      expect(find.text(CommonKeys.bulkSkippedReasons.en), findsOneWidget);
      expect(find.text('Coat: Used in other records'), findsNothing);

      await tester.tap(find.text(CommonKeys.bulkSkippedReasons.en));
      await tester.pumpAndSettle();
      expect(find.text('Coat: Used in other records'), findsOneWidget);

      await tester.tap(find.text(CatalogUiKeys.done.en));
      await tester.pumpAndSettle();
      await dialog;
    },
  );

  testWidgets('unknown delete failures are not labeled as in-use', (
    tester,
  ) async {
    late BuildContext context;
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: Builder(
            builder: (value) {
              context = value;
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    final dialog = BulkResultDialog.show(
      context,
      BulkResult<String>(
        successCount: 1,
        failures: [BulkFailure(item: 'Hat', reason: const NetworkFailure())],
      ),
      itemLabel: (item) => item,
      isDelete: true,
    );
    await tester.pumpAndSettle();

    expect(find.text('Deleted 1; could not delete 1 records.'), findsOneWidget);
    await tester.tap(find.text(CatalogUiKeys.done.en));
    await tester.pumpAndSettle();
    await dialog;
  });
}
