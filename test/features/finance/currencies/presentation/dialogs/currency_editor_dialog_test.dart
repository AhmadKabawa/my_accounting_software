import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/repositories/currency_country_lookup.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/usecase/create_currency_use_case.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/usecase/update_currency_use_case.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/cubit/currency_form_cubit.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/cubit/country_picker_cubit.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/dialogs/currency_rounding_preview.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding_method.dart';
import '../../../../../helpers/localized_app.dart';
import '../../../support/fake_finance_repositories.dart';

class _NoAccessRepository implements AccessRepository {
  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async =>
      throw UnimplementedError();
}

class _EmptyCountryLookup implements CurrencyCountryLookup {
  @override
  Future<Either<Failure, List<CountryOption>>> search(String query) async => const Right([]);
  @override
  Future<Either<Failure, CountryOption?>> byId(int id) async => const Right(null);
}

Future<void> _pumpEditor(WidgetTester tester) async {
  final access = AccessCubit(
    getMyAccess: GetMyAccessUseCase(_NoAccessRepository()),
  );
  final countries = CountryPickerCubit(_EmptyCountryLookup());
  final repository = FakeCurrencyRepository();
  final form = CurrencyFormCubit(
    createCurrency: CreateCurrencyUseCase(repository),
    updateCurrency: UpdateCurrencyUseCase(repository),
    flashMessages: FlashMessages(),
  );

  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider.value(value: access),
        BlocProvider.value(value: countries),
        BlocProvider.value(value: form),
      ],
      child: buildTestApp(
        home: const Scaffold(body: CurrencyEditorDialog()),
      ),
    ),
  );
  await tester.pumpAndSettle();

  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await form.close();
    await countries.close();
    await access.close();
  });
}

String _previewText(WidgetTester tester) => tester
    .widget<Text>(find.textContaining('123.456789'))
    .data!;

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('valid editor values show the localized rounded preview', (
    tester,
  ) async {
    await _pumpEditor(tester);
    await tester.enterText(find.byType(AppTextField).at(0), 'USD');
    await tester.enterText(find.byType(AppTextField).at(2), r'$');
    await tester.enterText(find.byType(AppTextField).at(3), '2');
    await tester.enterText(find.byType(AppTextField).at(4), '0');
    await tester.pumpAndSettle();

    final preview = _previewText(tester);
    expect(preview, contains('123.456789'));
    expect(preview, contains('123.46'));
    expect(preview, contains(r'$'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('invalid decimal places show unavailable without throwing', (
    tester,
  ) async {
    await _pumpEditor(tester);
    await tester.enterText(find.byType(AppTextField).at(3), '9');
    await tester.pumpAndSettle();

    expect(find.text('Rounding preview unavailable'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('invalid rounding increment shows unavailable without throwing', (
    tester,
  ) async {
    await _pumpEditor(tester);
    await tester.enterText(find.byType(AppTextField).at(4), '0.0000001');
    await tester.pumpAndSettle();

    expect(find.text('Rounding preview unavailable'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('preview supports halfUp, up, and down', (tester) async {
    for (final item in [
      (MoneyRoundingMethod.halfUp, '123'),
      (MoneyRoundingMethod.up, '124'),
      (MoneyRoundingMethod.down, '123'),
    ]) {
      await tester.pumpWidget(
        buildTestApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: buildCurrencyRoundingPreview(
                context: context,
                decimalPlaces: '0',
                roundingIncrement: '1',
                method: item.$1,
                currencyId: 1,
                symbol: 'USD',
                code: 'USD',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        _previewText(tester),
        contains('\u2068${item.$2}\u2069'),
      );
      expect(tester.takeException(), isNull);
    }
  });
}
