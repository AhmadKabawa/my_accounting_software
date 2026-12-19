part of 'barcode_control_panel_action.dart';

class _GenerateInternalBody extends StatefulWidget {
  const _GenerateInternalBody({
    required this.section,
    required this.variantIds,
  });
  final ProductBarcodesSection section;
  final List<int> variantIds;

  @override
  State<_GenerateInternalBody> createState() => _GenerateInternalBodyState();
}

class _GenerateInternalBodyState extends State<_GenerateInternalBody> {
  int? _requested;

  @override
  Widget build(BuildContext context) => SalesUnitsPanelForm(
    footer: AppButton(
      SalesUnitsKeys.generateInternalBarcode,
      size: AppButtonSize.small,
      onPressed: widget.variantIds.isEmpty
          ? null
          : () {
              var count = 0;
              for (final id in widget.variantIds) {
                if (widget.section.useInternalAsPrimary(id)) count++;
              }
              setState(() => _requested = count);
            },
    ),
    children: [
      const AppText(SalesUnitsKeys.draftSaveNotice),
      if (_requested case final count?)
        AppText.raw(
          (count == 0
                  ? ProductBarcodesKeys.bulkNoEmptyVariants
                  : ProductBarcodesKeys.bulkInternalRequested)
              .tr(context: context, namedArgs: {'count': count.toString()}),
        ),
    ],
  );
}

class _FactoryBarcodeBody extends StatefulWidget {
  const _FactoryBarcodeBody({required this.section, required this.targets});
  final ProductBarcodesSection section;
  final List<SalesUnitsSelectionRow> targets;

  @override
  State<_FactoryBarcodeBody> createState() => _FactoryBarcodeBodyState();
}

class _FactoryBarcodeBodyState extends State<_FactoryBarcodeBody> {
  final _barcode = TextEditingController();
  final Set<SalesUnitsRowKey> _handled = {};
  bool _busy = false;
  bool _reviewing = false;
  bool? _lastResult;

  SalesUnitsSelectionRow? get _next =>
      nextSalesUnitsTarget(widget.targets, _handled);

  void _apply() async {
    final target = _next;
    final barcode = BarcodeFormat.normalize(_barcode.text);
    if (target == null || barcode.isEmpty || _busy) return;
    if (target.key is! SavedSalesUnitsRowKey) return;
    setState(() => _busy = true);
    final result = await widget.section.addFactoryBarcodeWithPreflight(
      variantId: (target.key as SavedSalesUnitsRowKey).id,
      barcode: barcode,
      barcodeType: BarcodeFormat.detectType(barcode),
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _lastResult = result;
      if (result) {
        _reviewing = false;
        _handled.add(target.key);
        _barcode.clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final target = _next;
    return SalesUnitsPanelForm(
      footer: _reviewing
          ? Wrap(
              spacing: context.ui.spacing.sm,
              children: [
                AppButton(
                  CommonKeys.confirm,
                  size: AppButtonSize.small,
                  isLoading: _busy,
                  onPressed: _busy || target == null ? null : _apply,
                ),
                AppButton(
                  CommonKeys.cancel,
                  variant: AppButtonVariant.outlined,
                  size: AppButtonSize.small,
                  onPressed: _busy
                      ? null
                      : () => setState(() => _reviewing = false),
                ),
              ],
            )
          : AppButton(
              ProductBarcodesKeys.addFactoryBarcode,
              size: AppButtonSize.small,
              onPressed: target == null || _barcode.text.trim().isEmpty
                  ? null
                  : () => setState(() => _reviewing = true),
            ),
      children: [
        if (_reviewing) ...[
          const AppText(ProductBarcodesKeys.addFactoryBarcodeDescription),
          AppText.raw(target?.key.value ?? ''),
          AppText.raw(_barcode.text.trim()),
        ] else ...[
          AppTextField(
            density: AppDensity.compact,
            controller: _barcode,
            labelKey: SalesUnitsKeys.barcodeColumn,
            onChanged: (_) => setState(() => _lastResult = null),
            onSubmitted: () => setState(() => _reviewing = true),
          ),
          if (_lastResult == false)
            const AppText(SalesUnitsKeys.bulkSkipOperationFailed),
          const AppText(SalesUnitsKeys.draftSaveNotice),
        ],
      ],
    );
  }

  @override
  void dispose() {
    _barcode.dispose();
    super.dispose();
  }
}
