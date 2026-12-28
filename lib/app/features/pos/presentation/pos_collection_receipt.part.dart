part of 'pos_collection_dialog.dart';

extension _CollectionReceiptView on _CollectionState {
  CurrencyDisplay _display(CollectionReceipt receipt) => CurrencyDisplay(
    currencyId: receipt.amount.currencyId, decimalPlaces: receipt.decimals,
    label: receipt.currencyCode,
  );

  Future<void> _print(double width) async {
    if (!_allowed() || busy) return;
    _updateUi(() => printFailed = false);
    await _operation(() async {
      // A stale local POSTED response cannot reprint a subsequently reversed voucher.
      await flow.check();
      final receipt = flow.reply?.receipt;
      if (!_allowed() || flow.reply?.status != CollectionStatus.posted || receipt == null) return;
      final title = _K.voucher.tr(context: context);
      final lines = [
        title, receipt.reference,
        '${_K.customer.tr(context: context)}: ${receipt.customerName}',
        '${PosKeys.terminal.tr(context: context)}: ${receipt.terminal}',
        receipt.date.toLocal().toIso8601String(),
        AmountFormatter.format(receipt.amount, currency: _display(receipt)),
        for (final row in receipt.allocations)
          '${row.invoice} · ${AmountFormatter.format(row.amount, currency: _display(receipt))}',
      ];
      final document = PrintComposer.compose(
        template: PrintTemplate(
          id: 'builtin.pos.collection.${width.toInt()}', name: title,
          kind: PrintTemplateKind.label, printerRole: PrinterRole.receipt,
          widthMm: width, heightMm: null, schemaVersion: 1,
          margins: const PrintMargins(topMm: 3, bottomMm: 3, leftMm: 3, rightMm: 3),
          elements: const [PrintTextFieldElement(fieldId: 'collection', fontSizePt: 9)],
        ),
        records: [PrintRecord({'collection': PrintTextValue(lines.join('\n'))})],
        registry: PrintFieldRegistry(const [
          PrintFieldDefinition(id: 'collection', group: 'pos', type: PrintFieldType.text, labelKey: _K.voucher),
        ]),
      );
      try {
        final result = await widget.printer.print(document);
        if (mounted) _updateUi(() => printFailed =
            result is! Sent && result is! DialogOpened && result is! Cancelled);
      } catch (_) {
        if (mounted) _updateUi(() => printFailed = true);
      }
    });
  }

  Widget _recoveryBody() {
    final reply = flow.reply;
    final receipt = reply?.receipt;
    final status = switch (reply?.status) {
      CollectionStatus.posted => _K.posted,
      CollectionStatus.reversed => _K.reversed,
      CollectionStatus.cancelled => _K.cancelled,
      _ => _K.unknown,
    };
    return FormSection(children: [
      AppText(status, type: AppTextType.titleMedium),
      if (reply?.terminal != true) const AppText(_K.pending),
      AppText(_K.request),
      AppText.selectable(flow.pending!.id),
      if (receipt != null) ...[
        AppText.selectable(receipt.reference),
        AppText.raw(receipt.customerName),
        AppMoneyText(money: receipt.amount, currency: _display(receipt), textType: AppTextType.amountKpi),
        for (final row in receipt.allocations)
          Wrap(spacing: context.ui.spacing.sm, children: [
            AppText.raw(row.invoice),
            AppMoneyText(money: row.amount, currency: _display(receipt)),
          ]),
      ],
      if (reply?.status == CollectionStatus.posted) Wrap(
        spacing: context.ui.spacing.sm, runSpacing: context.ui.spacing.xs,
        children: [
          AppButton(PosKeys.print58, onPressed: busy ? null : () => _print(58)),
          AppButton(PosKeys.print80, onPressed: busy ? null : () => _print(80)),
        ],
      ),
      if (printFailed) const AppText(_K.printFailure),
      if (reply?.terminal != true && widget.session == flow.pending!.session)
        AppButton(_K.sameRetry, onPressed: busy ? null : () =>
            _operation(() => flow.retry(widget.session!))),
    ]);
  }
}
