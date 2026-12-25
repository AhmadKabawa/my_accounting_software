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
  _Invoices([this.quote]);

  final ApprovedExchangeRate? quote;
  int? requestedBranchId;

  @override
  Future<Either<Failure, ApprovedExchangeRate>> getLatestApprovedRate({
    required int fromCurrencyId,
    required int toCurrencyId,
    required int branchId,
    required DateTime onDate,
  }) async {
    requestedBranchId = branchId;
    return Right(quote!);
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

AccessSnapshot _access({bool costs = true, bool manualFx = false}) => AccessSnapshot(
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
  }) =>
      PurchaseInvoiceFormCubit(
        invoices: _Invoices(quote),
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

  test('a permitted manual FX override survives an invoice date change', () async {
    final quote = ApprovedExchangeRate(
      fromCurrencyId: 2,
      toCurrencyId: 1,
      rate: Decimal.parse('0.00645'),
      source: 'manual',
      rateId: 12,
      rateDate: DateTime(2026, 12, 24),
    );
    final cubit = build(_access(manualFx: true), quote: quote);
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
    await cubit.setManualRate(true);
    cubit.change((form) => form.copyWith(
      exchangeRate: '0.0065',
      exchangeRateReason: 'Supplier invoice quote',
    ));
    await cubit.selectDate(DateTime(2026, 12, 1));
    final ready = cubit.state as PurchaseInvoiceFormReady;
    expect(ready.manualRate, isTrue);
    expect(ready.form.exchangeRate, '0.0065');
    expect(ready.form.exchangeRateReason, 'Supplier invoice quote');
    await cubit.setManualRate(false);
    final reverted = cubit.state as PurchaseInvoiceFormReady;
    expect(reverted.manualRate, isFalse);
    expect(reverted.form.exchangeRate, '0.00645');
    expect(reverted.form.exchangeRateReason, '');
    await cubit.close();
  });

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
