import 'package:accounting_software/app/core/localization/keys/erp_error_keys.dart';
import 'package:accounting_software/app/core/foundation/money/fx_rate.dart';
import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/approved_exchange_rate.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_data.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_repository.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoices_repository.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/cubit/purchase_invoice_form_cubit.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/cubit/purchase_invoice_form_stash.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/cubit/purchase_invoice_form_state.dart';

class _Invoices extends Fake implements PurchaseInvoicesRepository {
  _Invoices([this.quote, this.failure]);

  final ApprovedExchangeRate? quote;
  final Failure? failure;
  int? requestedBranchId;

  @override
  Future<Either<Failure, ApprovedExchangeRate>> getLatestApprovedRate({
    required int fromCurrencyId,
    required int toCurrencyId,
    required int branchId,
    required DateTime onDate,
  }) async {
    requestedBranchId = branchId;
    final error = failure;
    return error == null ? Right(quote!) : Left(error);
  }
}

class _References extends Fake implements PurchaseInvoiceReferenceRepository {
  @override
  Future<Either<Failure, PurchaseCurrencyOption>> baseCurrency() async => Right(
    PurchaseCurrencyOption(
      id: 1,
      code: 'USD',
      name: 'Dollar',
      isBase: true,
      rounding: MoneyRounding(decimalPlaces: 2),
    ),
  );
}

AccessSnapshot _access({bool costs = true, bool manualFx = false}) =>
    AccessSnapshot(
      userId: 'buyer',
      username: 'buyer',
      email: null,
      isSuperAdmin: false,
      roles: const [],
      permissions: {
        const Permission('purchasing.view'),
        const Permission('purchasing.create'),
        if (costs) const Permission('costs.view'),
        if (manualFx) const Permission('fx.rate.manual'),
      },
      branches: const [
        AccessBranch(
          id: 1,
          code: 'B',
          name: 'Branch',
          canView: true,
          canOperate: true,
        ),
      ],
      warehouses: const [],
      posTerminals: const [],
    );

void main() {
  late PurchaseInvoiceFormStash stash;

  setUp(() => stash = PurchaseInvoiceFormStash());

  PurchaseInvoiceFormCubit build(
    AccessSnapshot access, {
    ApprovedExchangeRate? quote,
    Failure? failure,
  }) => PurchaseInvoiceFormCubit(
    invoices: _Invoices(quote, failure),
    references: _References(),
    stash: stash,
    readAccess: () => access,
    today: () => DateTime(2026, 12, 24),
  );

  test('a new invoice starts in the base currency at rate one', () async {
    final cubit = build(_access());
    await cubit.start(null);
    final ready = cubit.state as PurchaseInvoiceFormReady;
    expect(ready.form.currency?.id, 1);
    expect(ready.form.exchangeRate, '1');
    expect(ready.canSave, isFalse);
    await cubit.close();
  });

  test('the base currency keeps rate one without a manual switch', () async {
    final cubit = build(_access());
    await cubit.start(null);
    final ready = cubit.state as PurchaseInvoiceFormReady;
    expect(ready.isBaseCurrency, isTrue);
    expect(ready.manualRate, isFalse);
    expect(ready.form.exchangeRate, '1');
    await cubit.close();
  });

  test('entry is unavailable without the cost permission', () async {
    final cubit = build(_access(costs: false));
    await cubit.start(null);
    expect(cubit.state, isA<PurchaseInvoiceFormUnavailable>());
    await cubit.close();
  });

  test('foreign currency selection loads the branch-scoped FX quote', () async {
    final quote = ApprovedExchangeRate(
      fromCurrencyId: 2,
      toCurrencyId: 1,
      rate: Decimal.parse('0.00645'),
      source: 'manual',
      rateId: 12,
      rateDate: DateTime(2026, 12, 24),
      isStale: true,
    );
    final invoices = _Invoices(quote);
    final cubit = PurchaseInvoiceFormCubit(
      invoices: invoices,
      references: _References(),
      stash: stash,
      readAccess: () => _access(),
      today: () => DateTime(2026, 12, 24),
    );
    await cubit.start(null);
    await cubit.selectCurrency(
      PurchaseCurrencyOption(
        id: 2,
        code: 'SYP',
        name: 'Syrian pound',
        isBase: false,
        rounding: MoneyRounding(decimalPlaces: 0),
      ),
    );
    final ready = cubit.state as PurchaseInvoiceFormReady;
    expect(invoices.requestedBranchId, 1);
    expect(ready.fxQuote, quote);
    expect(ready.fxQuote?.isStale, isTrue);
    expect(ready.form.exchangeRate, '0.00645');
    await cubit.close();
  });

  test(
    'the purchase field uses the policy default, preserves a manual value on date change and restores approved sides',
    () async {
      final options = FxRateOptions.fromJson({
        'default_side': 'SELL',
        'rate_id': 12,
        'buy_quote': '142',
        'book_quote': '143',
        'sell_quote': '144',
        'min_quote': '141.12',
        'max_quote': '146.88',
        'max_deviation_percent': '2',
      });
      final quote = ApprovedExchangeRate(
        fromCurrencyId: 2,
        toCurrencyId: 1,
        rate: Decimal.parse('0.00694444'),
        source: 'manual',
        rateId: 12,
        options: options,
      );
      final currency = PurchaseCurrencyOption(
        id: 2,
        code: 'SYP',
        name: 'Syrian pound',
        isBase: false,
        rounding: MoneyRounding(decimalPlaces: 0),
      );
      final cubit = build(_access(manualFx: true), quote: quote);
      await cubit.start(null);
      await cubit.selectCurrency(currency);
      PurchaseInvoiceFormReady ready(PurchaseInvoiceFormCubit cubit) =>
          cubit.state as PurchaseInvoiceFormReady;
      expect(
        ready(cubit).form.rateSelection,
        options.approved(FxRateSide.sell),
      );
      cubit.selectRate(options.typed('146', FxRateSide.sell));
      await cubit.selectDate(DateTime(2026, 12, 1));
      expect(ready(cubit).manualRate, isTrue);
      expect(ready(cubit).form.rateSelection?.text, '146');
      expect(ready(cubit).form.exchangeRateReason, isEmpty);
      cubit.selectRate(options.approved(FxRateSide.book));
      expect(
        ready(cubit).form.rateSelection,
        options.approved(FxRateSide.book),
      );
      expect(ready(cubit).manualRate, isFalse);
      await cubit.close();

      final withoutManual = build(_access(), quote: quote);
      await withoutManual.start(null);
      await withoutManual.selectCurrency(currency);
      withoutManual.selectRate(options.typed('146', FxRateSide.sell));
      expect(
        ready(withoutManual).form.rateSelection,
        options.approved(FxRateSide.sell),
      );
      withoutManual.selectRate(options.approved(FxRateSide.buy));
      expect(
        ready(withoutManual).form.rateSelection,
        options.approved(FxRateSide.buy),
      );
      await withoutManual.close();
    },
  );

  test(
    'a missing approved rate supports manual input only with permission',
    () async {
      const missing = ValidationFailure(
        messageKey: ErpErrorKeys.transferRateInvalid,
      );
      final currency = PurchaseCurrencyOption(
        id: 2,
        code: 'SYP',
        name: 'Syrian pound',
        isBase: false,
        rounding: MoneyRounding(decimalPlaces: 0),
      );
      const manual = FxRateSelection(FxRateSide.manual, '144');
      for (final canManual in [false, true]) {
        final cubit = build(_access(manualFx: canManual), failure: missing);
        await cubit.start(null);
        await cubit.selectCurrency(currency);
        cubit.change((form) => form.copyWith(supplierId: 7));
        cubit.selectRate(manual);
        final current = cubit.state as PurchaseInvoiceFormReady;
        expect(current.missingApprovedRate, isTrue);
        expect(current.form.rateSelection, canManual ? manual : null);
        expect(current.form.exchangeRateReason, isEmpty);
        expect(current.form.exchangeRate, canManual ? isNotEmpty : isEmpty);
        await cubit.close();
      }

      final offline = build(
        _access(manualFx: true),
        failure: const NetworkFailure(),
      );
      await offline.start(null);
      await offline.selectCurrency(currency);
      offline.selectRate(manual);
      final current = offline.state as PurchaseInvoiceFormReady;
      expect(current.missingApprovedRate, isFalse);
      expect(current.form.rateSelection, isNull);
      await offline.close();
    },
  );

  test('a stashed new invoice is restored once', () async {
    final first = build(_access());
    await first.start(null);
    first.change((form) => form.copyWith(notes: 'kept'));
    expect(first.stashNew(), isTrue);
    await first.close();

    final second = build(_access());
    await second.start(null);
    expect((second.state as PurchaseInvoiceFormReady).form.notes, 'kept');
    await second.close();

    final third = build(_access());
    await third.start(null);
    expect((third.state as PurchaseInvoiceFormReady).form.notes, '');
    await third.close();
  });
}
