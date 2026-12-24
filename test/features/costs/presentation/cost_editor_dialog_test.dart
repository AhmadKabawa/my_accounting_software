import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/features/costs/domain/cost_change_preview.dart';
import 'package:accounting_software/app/features/costs/domain/cost_currency.dart';
import 'package:accounting_software/app/features/costs/domain/cost_adjustment.dart';
import 'package:accounting_software/app/features/costs/domain/cost_entry.dart';
import 'package:accounting_software/app/features/costs/domain/costs_query.dart';
import 'package:accounting_software/app/features/costs/domain/costs_repository.dart';
import 'package:accounting_software/app/features/costs/presentation/cost_editor_dialog.dart';
import 'package:accounting_software/app/features/costs/presentation/localization/costs_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/costs/presentation/cubit/costs_form_cubit.dart';
import '../../../helpers/localized_app.dart';

class _AccessRepository implements AccessRepository {
  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async => const Right(
    AccessSnapshot(userId: 'test', username: 'test', email: null,
      isSuperAdmin: false, roles: [], permissions: {Permission('costs.manage')},
      branches: [], warehouses: [], posTerminals: []),
  );
}

class _CostsRepository implements CostsRepository {
  @override
  bool get searchWasTruncated => false;
  @override
  Future<Either<Failure, List<CostCurrency>>> getActiveCurrencies() async =>
      const Right([
        CostCurrency(id: 1, code: 'USD', name: 'US Dollar', isBase: true),
        CostCurrency(id: 2, code: 'EUR', name: 'Euro'),
      ]);
  @override
  Future<Either<Failure, List<int>>> getProductVariantIds(int productId) async => const Right([7]);
  @override
  Future<Either<Failure, List<CostChangePreview>>> previewChange({
    required List<int> variantIds,
    required String newCost,
    CostCurrency? currency,
  }) async => const Right([]);
  @override
  Future<Either<Failure, Unit>> setVariantCost({required int variantId, required String cost, required int currencyId, required String reason}) async => const Right(unit);
  @override
  Future<Either<Failure, Unit>> setModelCost({required int productId, required String cost, required int currencyId, required String reason}) async => const Right(unit);
  @override
  Future<Either<Failure, PagedResult<CostEntry>>> getCosts(CostsQuery query) async => throw UnimplementedError();
  @override
  Future<Either<Failure, PagedResult<CostAdjustment>>> getHistory({required int page, required int pageSize, String? targetType, DateTime? from, DateTime? to}) async => throw UnimplementedError();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('cost editor requires a reason and rejects more than four decimals', (tester) async {
    await sl.reset();
    sl.registerFactory<FlashMessages>(FlashMessages.new);
    final access = AccessCubit(getMyAccess: GetMyAccessUseCase(_AccessRepository()));
    sl.registerSingleton<AccessCubit>(access);
    await access.load();
    final repository = _CostsRepository();
    sl.registerFactory<CostsFormCubit>(() => CostsFormCubit(repository));
    addTearDown(() async { await access.close(); await sl.reset(); });

    const row = CostEntry(variantId: 7, productId: 4, productName: 'Shirt',
      sku: 'SKU-7', currencyId: 1, currencyCode: 'USD', averageCost: '10.00',
      variantName: 'Blue / M', updatedAt: null);
    await tester.pumpWidget(buildTestApp(home: Builder(builder: (context) =>
      Scaffold(body: TextButton(onPressed: () => showCostEditor(context, row),
        child: const Text('Open editor'))))));
    await tester.tap(find.text('Open editor'));
    await tester.pumpAndSettle();

    expect(find.text('Edit cost'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
    final costFieldWidget = find.byWidgetPredicate(
      (widget) => widget is AppTextField && widget.labelKey == CostsKeys.averageCost,
    );
    expect(costFieldWidget, findsOneWidget);
    final costField = find.descendant(
      of: costFieldWidget,
      matching: find.byType(TextFormField),
    );
    expect(costField, findsOneWidget);
    await tester.enterText(costField, '1.12345');
    await tester.pump();
    expect(tester.widget<TextFormField>(costField).controller!.text, '1.12345');
    final saveButton = find.byWidgetPredicate(
      (widget) => widget is AppButton && widget.labelKey == CommonKeys.save,
    );
    expect(saveButton, findsOneWidget);
    expect(tester.widget<AppButton>(saveButton).onPressed, isNotNull);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();
    expect(find.text('Enter a non-negative cost with up to 4 decimal places'), findsOneWidget);

    await tester.enterText(costField, '0');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('A reason is required'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('You have unsaved changes'),
      findsOneWidget,
    );
    await tester.tap(find.text('Discard changes'));
    await tester.pumpAndSettle();
    expect(find.text('Edit cost'), findsNothing);
  });
}
