import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/costs/accounting_cost_operations.dart';
import 'package:accounting_software/app/core/foundation/costs/cost_change_preview.dart';
import 'package:accounting_software/app/core/foundation/costs/cost_currency.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_controller.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_context.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/variant_scope.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_cost_keys.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_cost_panel.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_module.dart';
import '../../../../helpers/localized_app.dart';

class _Costs extends Fake implements AccountingCostOperations {
  _Costs({required this.previewFails});
  final bool previewFails;
  int executed = 0;

  @override
  Future<Either<Failure, List<CostChangePreview>>> previewChange({
    required List<int> variantIds,
    required String newCost,
    CostCurrency? currency,
  }) async => previewFails
      ? const Left(ServerFailure())
      : const Right([
          CostChangePreview(
            variantId: 1,
            quantityOnHand: '2',
            oldAverageCost: '4',
            newAverageCost: '5',
            valuationDelta: '2',
          ),
        ]);

  @override
  Future<Either<Failure, CostBatchResult>> setVariantsCost({
    required List<int> variantIds,
    required String cost,
    required int currencyId,
    required String reason,
  }) async {
    executed++;
    return const Right(CostBatchResult(batchId: 'b', affectedCount: 1));
  }
}

Finder _field(ProductCostKeys key) => find.descendant(
  of: find.byWidgetPredicate((w) => w is AppTextField && w.labelKey == key),
  matching: find.byType(EditableText),
);

Finder get _apply => find.widgetWithText(AppButton, 'Change cost');

Future<void> _pumpAndPreview(WidgetTester tester, _Costs costs) async {
  useTranslations(const Locale('en'));
  setScreenSize(tester, const Size(1200, 1400));
  final controller = WorkPanelController<VariantScope<int>>();
  addTearDown(controller.dispose);
  controller.open('cost', 1, const WholeProduct<int>(), WorkPanelMode.action);
  await tester.pumpWidget(
    buildTestApp(
      locale: const Locale('en'),
      direction: TextDirection.ltr,
      theme: AppTheme.light(),
      home: Scaffold(
        body: ProductCostPanel(
          request: ProductModuleRequest(
            product: ProductContext(
              id: 1,
              name: 'Model',
              modelCode: 'ABC',
              status: 'published',
              activeCount: 1,
              inactiveCount: 0,
              colors: const [],
              sizes: const [],
              variants: const [
                ProductContextVariant(id: 1, sku: 'ABC-1', active: true),
              ],
              costUniform: true,
            ),
            initialScope: const WholeProduct<int>(),
            readOnly: false,
            controller: controller,
            invalidate: () {},
            onClose: () {},
          ),
          costs: costs,
          currencies: const [
            CostCurrency(id: 1, code: 'USD', name: 'Dollar', isBase: true),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.enterText(_field(ProductCostKeys.amount), '5');
  await tester.enterText(_field(ProductCostKeys.reason), 'count fix');
  await tester.pumpAndSettle();
  final preview = find.widgetWithText(AppButton, 'Preview impact');
  await tester.ensureVisible(preview);
  await tester.tap(preview);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a failed preview blocks execution', (tester) async {
    final costs = _Costs(previewFails: true);
    await _pumpAndPreview(tester, costs);
    expect(tester.widget<AppButton>(_apply).onPressed, isNull);
    expect(costs.executed, 0);
  });

  testWidgets('execution waits for the confirmation', (tester) async {
    final costs = _Costs(previewFails: false);
    await _pumpAndPreview(tester, costs);
    await tester.tap(_apply);
    await tester.pumpAndSettle();
    expect(find.byType(ConfirmDialogContent), findsOneWidget);
    expect(costs.executed, 0);
    await tester.tap(
      find.descendant(
        of: find.byType(ConfirmDialogContent),
        matching: find.text('Change cost'),
      ),
    );
    // The panel keeps its progress indicator until the host reloads it.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(costs.executed, 1);
  });
}
