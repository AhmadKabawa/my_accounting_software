import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/price_list_editor_dialog.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/price_list_form_cubit.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart' show PricingLookupOption;
import '../../helpers/screen_matrix.dart';

class _Repository implements PricingRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('price-list editor fits the 360/600/900/1200 RTL matrix', (tester) async {
    for (final width in [360.0, 600.0, 900.0, 1200.0]) {
      final repository = _Repository();
      await pumpScreenMatrix(tester, width: width, direction: TextDirection.rtl, dark: false,
        home: BlocProvider(
          create: (_) => PriceListFormCubit(repository),
          child: Scaffold(body: SingleChildScrollView(child: PriceListEditorDialog(
            currencies: const [PricingLookupOption(id: 1, label: 'USD', code: 'USD')],
            currencyEditable: true,
          ))),
        ),
      );
    }
  });
}
