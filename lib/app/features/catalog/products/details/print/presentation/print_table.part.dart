part of 'print_tab.dart';

extension _PrintTable on _PrintTabState {
  SalesUnitsTabSpec<_Row> _spec(PrintTabState state) {
    final records = {
      for (final row
          in state.data?.records ?? const <ProductPrintLoadedRecord>[])
        row.variantId: row.record,
    };
    SalesUnitsColumn<_Row> column(
      String id,
      AppKey title,
      Widget Function(_Row) build,
    ) => SalesUnitsColumn(
      id: id,
      titleKey: title,
      width: SalesUnitsColumnWidths.standard,
      controlStateForRow: (_) => const SalesUnitsControlState.enabled(),
      displayCellBuilder: (_, row) => build(row),
    );
    return SalesUnitsTabSpec(
      tab: SalesUnitsTab.print,
      titleKey: K.tab,
      viewModeControl: const SalesUnitsControlState.disabled(
        SalesUnitsKeys.controlUnavailable,
      ),
      generateControl: const SalesUnitsControlState.disabled(
        SalesUnitsKeys.controlUnavailable,
      ),
      primaryActionControl: const SalesUnitsControlState.enabled(),
      primaryActionLabelKey: K.tab,
      columns: SalesUnitsColumnSet(
        identityColumn: salesUnitsIdentityColumn<int>(),
        columns: [
          column(
            'copies',
            K.copies,
            (r) => _counter(
              state.copies[r.data] ?? 1,
              (n) => cubit.setCopies([r.data!], n),
            ),
          ),
          column(
            'ready',
            K.readiness,
            (r) => AppText(
              !r.isActive ? K.inactive : state.readiness(r.data!) ?? K.select,
            ),
          ),
          column(
            'barcode',
            ProductPrintKeys.barcode,
            (r) => AppText.raw(switch (records[r.data]?['barcode']) {
              PrintBarcodeValue(:final value) => value,
              _ => SalesUnitsKeys.valueUnavailable.tr(context: context),
            }),
          ),
          column(
            'price',
            ProductPrintKeys.price,
            (r) => AppText.raw(switch (records[r.data]?['price']) {
              PrintMoneyValue value => value.formatForPrint(),
              _ => SalesUnitsKeys.valueUnavailable.tr(context: context),
            }),
          ),
          column(
            'status',
            K.status,
            (r) => AppText(
              r.isActive
                  ? SalesUnitsKeys.activeVariant
                  : SalesUnitsKeys.inactiveVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _counter(int n, ValueChanged<int> update) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppButton.raw('−', onPressed: n > 1 ? () => update(n - 1) : null),
        AppText.raw(' $n '),
        AppButton.raw(
          '+',
          onPressed: n < LabelLimits.maxCopies ? () => update(n + 1) : null,
        ),
      ],
    ),
  );
}
