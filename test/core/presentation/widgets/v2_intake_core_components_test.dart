import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/allocation_table/allocation_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/app_matrix_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stepper/app_stepper.dart';
import 'package:accounting_software/app/core/presentation/widgets/balance_strip/balance_strip.dart';
import 'package:accounting_software/app/core/presentation/widgets/status_stepper/status_stepper.dart';
import 'package:accounting_software/app/core/presentation/widgets/sticky_summary_bar/sticky_summary_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/variant_matrix_entry/variant_matrix_entry.dart';

import '../../../helpers/localized_app.dart';

void main() {
  setUp(() => useTranslations(const Locale('en')));
  Widget host(Widget child) => buildTestApp(
    direction: TextDirection.ltr,
    home: Scaffold(body: child),
  );

  testWidgets('StatusStepper delegates completed-step navigation', (
    tester,
  ) async {
    final tapped = <int>[];
    await tester.pumpWidget(
      host(
        StatusStepper(
          steps: const [
            StatusStep(label: CommonKeys.cancel),
            StatusStep(label: CommonKeys.confirm),
          ],
          currentIndex: 1,
          onCompletedStepTap: tapped.add,
        ),
      ),
    );
    expect(find.byType(AppStepper), findsOneWidget);
    await tester.tap(find.byType(InkWell).first);
    expect(tapped, [0]);
  });

  testWidgets('StickySummaryBar highlights a mismatch', (tester) async {
    await tester.pumpWidget(
      host(
        StickySummaryBar(
          items: [
            StickySummaryItem(
              label: CommonKeys.cancel,
              value: const Text('10'),
            ),
          ],
          hasMismatch: true,
          mismatchLabel: CommonKeys.confirm,
        ),
      ),
    );
    expect(find.text('10'), findsOneWidget);
    expect(find.text('Confirm'), findsOneWidget);
  });

  testWidgets('BalanceStrip shows before and after values', (tester) async {
    await tester.pumpWidget(
      host(
        BalanceStrip(
          beforeLabel: CommonKeys.cancel,
          beforeValue: const Text('10'),
          afterLabel: CommonKeys.confirm,
          afterValue: const Text('15'),
          change: BalanceChange.increase,
        ),
      ),
    );
    expect(find.text('10'), findsOneWidget);
    expect(find.text('15'), findsOneWidget);
  });

  testWidgets('AllocationTable sorts oldest-first without mutating input', (
    tester,
  ) async {
    final rows = [
      AllocationTableRow(
        id: 'new',
        date: DateTime(2026, 2),
        sourceLabel: 'New invoice',
        remainingValue: const Text('20'),
        allocationEditor: const Text('0'),
      ),
      AllocationTableRow(
        id: 'old',
        date: DateTime(2026, 1),
        sourceLabel: 'Old invoice',
        remainingValue: const Text('30'),
        allocationEditor: const Text('0'),
      ),
    ];
    await tester.pumpWidget(
      host(
        AllocationTable(
          rows: rows,
          sourceHeader: CommonKeys.cancel,
          dateHeader: CommonKeys.confirm,
          remainingHeader: CommonKeys.cancel,
          allocationHeader: CommonKeys.confirm,
        ),
      ),
    );
    final table = tester.widget<AllocationTable>(find.byType(AllocationTable));
    await tester.pumpWidget(host(SizedBox(width: 360, child: table)));
    expect(find.byType(DataTable), findsNothing);
    final oldY = tester.getTopLeft(find.text('2026-01-01')).dy;
    final newY = tester.getTopLeft(find.text('2026-02-01')).dy;
    expect(oldY, lessThan(newY));
    expect(rows.first.id, 'new');
  });

  testWidgets('VariantMatrixEntry reuses AppMatrixEditor', (tester) async {
    final controller = MatrixController(
      rows: const [MatrixAxisItem(id: 'blue', label: 'Blue')],
      columns: const [MatrixAxisItem(id: 'small', label: 'Small')],
      layers: const [
        MatrixLayer(
          id: 'quantity',
          labelKey: CommonKeys.confirm,
          kind: MatrixValueKind.integer,
        ),
      ],
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(host(VariantMatrixEntry(controller: controller)));
    expect(find.byType(AppMatrixEditor), findsOneWidget);
    final editor = tester.widget<AppMatrixEditor>(find.byType(AppMatrixEditor));
    expect(editor.allowEnableDisabledCells, isFalse);
    expect(find.text('Blue'), findsOneWidget);
    expect(find.text('Small'), findsOneWidget);
  });
}
