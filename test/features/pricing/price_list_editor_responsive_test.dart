import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/pricing/price_lists/domain/price_list.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/price_list_editor_dialog.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/price_list_form_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import '../../helpers/screen_matrix.dart';

class _Repository implements PricingRepository {
  PriceListDraft? savedDraft;

  @override
  Future<Either<Failure, PriceList>> savePriceList({
    int? id,
    required PriceListDraft draft,
  }) async {
    savedDraft = draft;
    return Right(
      PriceList(
        id: 1,
        name: draft.name,
        code: draft.code,
        currencyId: draft.currencyId,
        currencyCode: 'USD',
        currencyName: 'US Dollar',
        priceType: draft.priceType,
        isDefault: false,
        isActive: draft.isActive,
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('price-list form submission retains the base currency id', () async {
    final repository = _Repository();
    final cubit = PriceListFormCubit(repository);
    await cubit.save(
      draft: const PriceListDraft(
        name: 'Retail',
        code: 'RTL',
        currencyId: 1,
        priceType: 'retail',
        isActive: true,
      ),
    );
    expect(repository.savedDraft?.currencyId, 1);
    await cubit.close();
  });

  testWidgets('price-list currency is fixed to the base currency', (
    tester,
  ) async {
    final repository = _Repository();
    await pumpScreenMatrix(
      tester,
      width: 900,
      direction: TextDirection.ltr,
      dark: false,
      home: BlocProvider(
        create: (_) => PriceListFormCubit(repository),
        child: Scaffold(
          body: PriceListEditorDialog(
            duplicate: false,
            currencies: const [
              PricingLookupOption(
                id: 1,
                label: 'US Dollar',
                code: 'USD',
                isBase: true,
              ),
              PricingLookupOption(id: 2, label: 'Syrian Pound', code: 'SYP'),
            ],
          ),
        ),
      ),
    );
    final picker = tester.widget<CoreEntityPickerField<int>>(
      find.byType(AppEntityPickerAdapter<int>),
    );
    expect(picker.selected, [1]);
    expect(picker.enabled, isFalse);
  });

  testWidgets('price-list editor fits the 360/600/900/1200 RTL matrix', (
    tester,
  ) async {
    for (final width in [360.0, 600.0, 900.0, 1200.0]) {
      final repository = _Repository();
      await pumpScreenMatrix(
        tester,
        width: width,
        direction: TextDirection.rtl,
        dark: false,
        home: BlocProvider(
          create: (_) => PriceListFormCubit(repository),
          child: Scaffold(
            body: PriceListEditorDialog(
              duplicate: false,
              currencies: const [
                PricingLookupOption(
                  id: 1,
                  label: 'USD',
                  code: 'USD',
                  isBase: true,
                ),
                PricingLookupOption(id: 2, label: 'SYP', code: 'SYP'),
              ],
            ),
          ),
        ),
      );
    }
  });
}
