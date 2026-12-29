part of 'pos_payment.dart';

extension _PaymentPrinting on _PosPaymentState {
  Future<void> _readPrinting() async {
    try {
      final enabled = await c.autoPrintEnabled();
      final paper = await c.paperWidth();
      _updateUi(() {
        printing = enabled;
        width = paper;
      });
    } catch (_) {
      // If reading failed, respect a possible pause until the user opts in.
      _updateUi(() {
        printing = false;
        printError = true;
      });
    } finally {
      _updateUi(() => printLoading = false);
    }
  }

  Future<void> _savePrinting({bool? enabled, int? paper}) async {
    if (locked || !c.inScope) return;
    _updateUi(() {
      printLoading = true;
      printing = enabled ?? printing;
      width = paper ?? width;
      if (!printing) gift = false;
    });
    try {
      if (enabled != null) await c.rememberAutoPrint(enabled);
      if (paper != null) await c.savePaper(paper);
    } catch (_) {
      _updateUi(() => printError = true);
    } finally {
      _updateUi(() => printLoading = false);
    }
  }

  Widget _printSettings(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      Wrap(
        spacing: context.ui.spacing.sm,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          AppSwitch(
            value: printing,
            loading: printLoading,
            labelKey: PosCounterKeys.autoPrint,
            onChanged: locked ? null : (v) => _savePrinting(enabled: v),
          ),
          if (printing)
            AppDropdownMenu(
              anchorBuilder: (_, toggle, open) => AppButton(
                gift
                    ? PosCounterKeys.gift
                    : width == 58
                    ? PosCounterKeys.roll58
                    : PosCounterKeys.roll80,
                icon: AppIcons.printer,
                size: AppButtonSize.small,
                variant: AppButtonVariant.outlined,
                onPressed: locked ? null : toggle,
              ),
              children: [
                for (final paper in [58, 80])
                  AppDropdownItem(
                    label: paper == 58
                        ? PosCounterKeys.roll58
                        : PosCounterKeys.roll80,
                    selected: width == paper,
                    onPressed: () => _savePrinting(paper: paper),
                  ),
                AppDropdownItem(
                  label: PosCounterKeys.gift,
                  selected: gift,
                  onPressed: () => _updateUi(() => gift = !gift),
                ),
              ],
            ),
        ],
      ),
      if (printError)
        const AppText(PosCounterKeys.unsavedPrint, type: AppTextType.bodySmall),
    ],
  );
}
