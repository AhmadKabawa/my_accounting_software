import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/usecase/create_exchange_rate_use_case.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/cubit/exchange_rate_form_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_launcher.dart';
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/usecase/get_currencies_use_case.dart';

import '../../../support/fake_finance_repositories.dart';
import '../../../../../helpers/localized_app.dart';

class _NoAccessRepository implements AccessRepository {
  _NoAccessRepository({this.canManage = false});

  final bool canManage;
  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async => Right(
    AccessSnapshot(
      userId: 'finance-viewer',
      username: 'finance-viewer',
      email: null,
      isSuperAdmin: false,
      roles: [],
      permissions: {
        Permissions.finance.view,
        if (canManage) Permissions.fxRates.manage,
        if (canManage) Permissions.fxRates.manual,
      },
      branches: [],
      warehouses: [],
      posTerminals: [],
    ),
  );
}

Future<void> _openEditor(
  WidgetTester tester, {
  ExchangeRate? seed,
  bool duplicate = false,
  bool canManage = false,
}) async {
  final access = AccessCubit(
    getMyAccess: GetMyAccessUseCase(_NoAccessRepository(canManage: canManage)),
  );
  await access.load();
  final currencies = CurrencyOptionsCubit(
    GetCurrenciesUseCase(FakeCurrencyRepository()),
    access,
  );
  await currencies.load();
  final form = ExchangeRateFormCubit(
    createRate: CreateExchangeRateUseCase(FakeExchangeRatesRepository()),
    flashMessages: FlashMessages(),
  );

  if (sl.isRegistered<ExchangeRateFormCubit>()) {
    await sl.unregister<ExchangeRateFormCubit>();
  }
  sl.registerFactory<ExchangeRateFormCubit>(() => form);

  await tester.pumpWidget(
    BlocProvider.value(
      value: access,
      child: buildTestApp(
        home: BlocProvider.value(
          value: currencies,
          child: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showExchangeRateEditor(
                  context,
                  seed: seed,
                  duplicate: duplicate,
                ),
                child: const Text('Open editor'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open editor'));
  await tester.pumpAndSettle();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await access.close();
    await currencies.close();
    if (sl.isRegistered<ExchangeRateFormCubit>()) {
      await sl.unregister<ExchangeRateFormCubit>();
    }
  });
}

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('book follows the midpoint until edited and can be reset', (
    tester,
  ) async {
    await _openEditor(tester, canManage: true);
    final fields = find.byType(AppTextField);
    expect(
      tester.widget<AppTextField>(fields.at(0)).labelKey.key,
      endsWith('.buyQuote'),
    );
    expect(
      tester.widget<AppTextField>(fields.at(1)).labelKey.key,
      endsWith('.sellQuote'),
    );
    expect(
      tester.widget<AppTextField>(fields.at(2)).labelKey.key,
      endsWith('.bookQuote'),
    );
    String book() => tester.widget<AppTextField>(fields.at(2)).controller.text;
    await tester.enterText(fields.at(0), '١٤٢');
    await tester.enterText(fields.at(1), '۱۴۴');
    await tester.pumpAndSettle();
    expect(book(), '143');
    await tester.enterText(fields.at(2), '١٤٢٫٥');
    await tester.enterText(fields.at(1), '146');
    expect(book(), '142.5');
    await tester.ensureVisible(find.text('Use midpoint'));
    await tester.tap(find.text('Use midpoint'));
    await tester.pumpAndSettle();
    expect(book(), '144');
  });

  testWidgets('quotes are grouped and a deleted book follows the midpoint', (
    tester,
  ) async {
    await _openEditor(tester, canManage: true);
    final fields = find.byType(AppTextField);
    String text(int index) =>
        tester.widget<AppTextField>(fields.at(index)).controller.text;
    expect(text(3), 'Rate from the money exchanger');
    await tester.enterText(fields.at(0), '14000');
    await tester.enterText(fields.at(1), '14200');
    expect(text(0), '14,000');
    expect(text(2), '14,100');
    await tester.enterText(fields.at(2), '14050');
    await tester.enterText(fields.at(2), '');
    await tester.enterText(fields.at(1), '14400');
    expect(text(2), '14,200');
  });

  testWidgets('add dialog starts with empty buy book sell and note fields', (
    tester,
  ) async {
    await _openEditor(tester);

    expect(find.byType(AppTextField), findsNWidgets(4));
    final fields = tester
        .widgetList<AppTextField>(find.byType(AppTextField))
        .toList();
    expect(fields, hasLength(4));
    expect(fields.every((field) => field.controller.text.isEmpty), isTrue);
    expect(find.byType(AppSwitch), findsOneWidget);
    expect(tester.widget<AppSwitch>(find.byType(AppSwitch)).onChanged, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('manager can approve a new quote', (tester) async {
    await _openEditor(tester, canManage: true);
    final control = tester.widget<AppSwitch>(find.byType(AppSwitch));
    expect(control.value, isFalse);
    expect(control.onChanged, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('similar-rate dialog copies values but starts unapproved', (
    tester,
  ) async {
    final seed = ExchangeRate(
      id: 71,
      fromCurrencyId: 10,
      toCurrencyId: 20,
      rate: '1.23456789',
      buyQuote: '1.20000000',
      bookQuote: '1.23456789',
      sellQuote: '1.25000000',
      rateDate: DateTime.utc(2001, 2, 3),
      source: 'manual',
      note: 'copied note',
      isApproved: true,
    );
    await _openEditor(tester, seed: seed, duplicate: true);

    expect(find.byType(AppTextField), findsNWidgets(4));
    final fields = tester
        .widgetList<AppTextField>(find.byType(AppTextField))
        .toList();
    expect(fields, hasLength(4));
    expect(fields[0].controller.text, seed.buyQuote);
    expect(fields[2].controller.text, seed.bookQuote);
    expect(fields[1].controller.text, seed.sellQuote);
    expect(fields[3].controller.text, seed.note);

    final currencyPickers = tester.widgetList<CoreEntityPickerField<int>>(
      find.byType(CoreEntityPickerField<int>),
    );
    expect(currencyPickers, hasLength(1));
    expect(currencyPickers.single.selected, [seed.toCurrencyId]);

    final dateField = tester.widget<AppDatePickerField>(
      find.byType(AppDatePickerField),
    );
    expect(dateField.value, isNot(seed.rateDate));

    final approvedSwitch = tester.widget<AppSwitch>(find.byType(AppSwitch));
    expect(approvedSwitch.value, isFalse);
    expect(approvedSwitch.onChanged, isNull);
    expect(tester.takeException(), isNull);
  });
}
