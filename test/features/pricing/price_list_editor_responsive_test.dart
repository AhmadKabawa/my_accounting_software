import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/price_list_editor_dialog.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/price_list_form_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker_adapter.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import '../../helpers/screen_matrix.dart';

class _Repository implements PricingRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {

  testWidgets('price-list currency is fixed to the base currency', (tester) async {
    final repository = _Repository();
    await pumpScreenMatrix(tester, width: 900, direction: TextDirection.ltr, dark: false,
      home: BlocProvider(
        create: (_) => PriceListFormCubit(repository),
        child: Scaffold(body: PriceListEditorDialog(
          duplicate: false, repository: repository,
          currencies: const [
            PricingLookupOption(id: 1, label: 'US Dollar', code: 'USD', isBase: true),
            PricingLookupOption(id: 2, label: 'Syrian Pound', code: 'SYP'),
          ],
          currencyEditable: true,
        )),
      ),
    );
    final picker = tester.widget<AppEntityPickerAdapter<int>>(find.byType(AppEntityPickerAdapter<int>));
    expect(picker.selected, [1]);
    expect(picker.enabled, isFalse);
  });

  testWidgets('price-list editor fits the 360/600/900/1200 RTL matrix', (tester) async {
    for (final width in [360.0, 600.0, 900.0, 1200.0]) {
      final repository = _Repository();
      await pumpScreenMatrix(tester, width: width, direction: TextDirection.rtl, dark: false,
        home: BlocProvider(
          create: (_) => PriceListFormCubit(repository),
          child: Scaffold(body: PriceListEditorDialog(
            duplicate: false, repository: repository,
            currencies: const [PricingLookupOption(id: 1, label: 'USD', code: 'USD', isBase: true), PricingLookupOption(id: 2, label: 'SYP', code: 'SYP')],
            currencyEditable: true,
          )),
        ),
      );
    }
  });
}
