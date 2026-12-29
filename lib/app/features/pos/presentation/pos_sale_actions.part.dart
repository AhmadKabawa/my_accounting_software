part of 'pos_sale.dart';

extension _PosSaleActions on _PosSaleState {
  Future<void> _dialog(Future<void> Function() task) async {
    if (modal || c.busy) return;
    modal = true;
    try {
      await task();
    } catch (e) {
      c.report(e);
    } finally {
      modal = false;
      _focus();
    }
  }

  Future<void> _addExpense() =>
      _dialog(() => widget.onAddExpense!(context, c.session!));

  Future<void> _openExpenses() =>
      _dialog(() => context.push<void>(PosRoutes.expensesFor(c.session!)));

  Future<void> _openHistory() => _dialog(
    () =>
        context.push<void>(PosRoutes.history.path, extra: PosRoutes.sale.path),
  );

  Future<void> _openSales({bool findingReturn = false}) => _dialog(() async {
    final shift = c.shift!;
    final branch = c.access.state.snapshot?.branches
        .where((branch) => branch.id == shift.branchId)
        .firstOrNull;
    if (branch == null) return;

    final router = GoRouter.of(context);
    final delegate = router.routerDelegate;
    final sale = delegate.currentConfiguration;
    final restored = Completer<void>();

    void onNavigation() {
      if (delegate.currentConfiguration == sale && !restored.isCompleted) {
        restored.complete();
      }
    }

    final entry = SalesPosEntry(
      branchId: branch.id,
      branchName: branch.name,
      sessionId: findingReturn ? null : shift.id,
      sessionLabel: findingReturn ? null : shift.terminalName,
      onReturnToSale: () => router.restore(sale),
    );
    delegate.addListener(onNavigation);
    try {
      await Future.any([
        router.push<void>(SalesRoutes.list.path, extra: entry),
        restored.future,
      ]);
    } finally {
      delegate.removeListener(onNavigation);
      entry.guard.dispose();
    }
  });

  Future<void> _scan(ScanEvent event) async {
    final changedId = await c.scan(event.value);
    if (!mounted) return;
    if (changedId != null) {
      final index = c.basket!.lines.indexWhere(
        (line) => line.variant.id == changedId,
      );
      if (index >= 0) _added();
    }
    if (c.sound) {
      await SystemSound.play(
        changedId == null ? SystemSoundType.alert : SystemSoundType.click,
      );
    }
    if (!mounted) return;
    if (changedId != null) {
      flashTimer?.cancel();
      _updateUi(() => scanFlash = true);
      flashTimer = Timer(const Duration(milliseconds: 500), () {
        if (mounted) _updateUi(() => scanFlash = false);
      });
    }
    _focus();
  }

  Future<void> _search() async {
    if (!c.editable) return;
    if (!PosLayout.compact(context)) {
      searchFocus.requestFocus();
      return;
    }
    await this._dialog(() async {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (context) => SafeArea(
          child: FractionallySizedBox(
            heightFactor: .82,
            child: Padding(
              padding: EdgeInsets.all(
                context.ui.spacing.sm,
              ).copyWith(bottom: MediaQuery.viewInsetsOf(context).bottom),
              child: PosCatalog(
                controller: c,
                focus: searchFocus,
                scanService: widget.scanService,
                onScan: _scan,
                onAdded: () {
                  _added();
                  Navigator.pop(context);
                },
              ),
            ),
          ),
        ),
      );
    });
  }

  Future<void> _printSale({required bool draft}) => _dialog(() async {
    await c.scans.drained;
    if (!mounted || !c.editable) return;
    await c.perform(() async {
      if (draft) await c.save();
      final snapshot = draft ? c.draft : c.lastReceipt;
      if (!mounted || snapshot == null) return;
      if (!await printPosSnapshot(
        context,
        c,
        widget.printer!,
        snapshot,
        draft: draft,
      )) {
        c.notice = PosCounterKeys.printError;
      }
    });
  });

  Future<void> _pay() async {
    if (!c.canPay) return;
    await this._dialog(() async {
      await c.scans.drained;
      if (!mounted || !c.canPay) return;
      List<PosPaymentAccount>? eligible;
      await c.perform(() async {
        await c.save();
        if (c.draft != null)
          eligible = await c.repo.paymentAccounts(c.session!);
      });
      final draft = c.draft;
      final accounts = eligible;
      if (draft == null || accounts == null || !mounted || !c.canPay) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => PosPayment(
          controller: c,
          accounts: accounts,
          draft: draft,
          preferExact: true,
        ),
      );
    });
  }

  Future<void> _discount([int? index]) async {
    if (!c.can('sales.discount') || !c.editable || c.basket!.lines.isEmpty)
      return;
    await this._dialog(() async {
      final amount = await showDialog<Decimal>(
        context: context,
        builder: (_) => PosInlineDiscount(controller: c, index: index),
      );
      if (mounted && amount != null) await c.discount(amount, index: index);
    });
  }

  Future<void> _qty(int index) async {
    await this._dialog(() async {
      final value = await posAmountDialog(
        context,
        PosKeys.quantity,
        c.basket!.lines[index].quantity.toString(),
      );
      if (value != null) await c.quantity(index, posDecimal(value));
    });
  }

  Future<void> _variant(int index) async {
    await this._dialog(() async {
      final replacement = await showPosMatrix(
        context,
        c,
        c.basket!.lines[index].variant,
      );
      if (replacement != null) await c.replaceVariant(index, replacement);
    });
  }

  Future<void> _stock(int index) => this._dialog(
    () => showOtherBranches(context, c, c.basket!.lines[index].variant),
  );
  Future<void> _reprice(PosJson list, int currency) async {
    await this._dialog(() async {
      final old = c.basket!;
      if (old.lines.isNotEmpty &&
          !await posConfirm(
            context,
            old.currency == currency
                ? PosKeys.priceChanged
                : PosKeys.currencyDiscountReset,
          ))
        return;
      await c.changeList(list, invoiceCurrency: currency);
      if (!mounted || c.notice != null || old.lines.isEmpty) return;
      final next = c.basket!;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const AppText(PosKeys.priceChanged),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final row in next.lines) ...[
                  AppText.raw(
                    row.variant.title ??
                        PosKeys.unknownProduct.tr(context: context),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      posMoney(
                        c,
                        old.lines
                            .firstWhere((l) => l.variant.id == row.variant.id)
                            .variant
                            .price!,
                      ),
                      posMoney(c, row.variant.price!),
                    ],
                  ),
                ],
              ],
            ),
          ),
          actions: [
            AppButton(PosKeys.confirm, onPressed: () => Navigator.pop(context)),
          ],
        ),
      );
    });
  }

  Future<void> _hold() async {
    if (c.editable && c.basket!.lines.isNotEmpty) {
      await c.scans.drained;
      await c.hold();
      await _heldCount();
      _focus();
    }
  }

  Future<void> _held() async {
    await this._dialog(() async {
      await showDialog<void>(
        context: context,
        builder: (_) => PosHeld(controller: c),
      );
      await _heldCount();
    });
  }

  void _adjust(bool increment) {
    final lines = c.basket!.lines;
    if (!_textEditing &&
        !modal &&
        c.editable &&
        selected >= 0 &&
        selected < lines.length) {
      final value =
          lines[selected].quantity + (increment ? Decimal.one : -Decimal.one);
      if (value > Decimal.zero) c.quantity(selected, value);
    }
    _focus();
  }

  Future<void> _remove(int index) async {
    await c.remove(index);
    if (mounted) _updateUi(() => selected = 0);
    _focus();
  }
}
