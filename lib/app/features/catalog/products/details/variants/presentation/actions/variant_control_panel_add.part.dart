part of 'variant_control_panel_action.dart';

class _AddVariantBody extends StatefulWidget {
  const _AddVariantBody({required this.cubit, required this.onClose});
  final VariantsSectionCubit cubit;
  final VoidCallback onClose;

  @override
  State<_AddVariantBody> createState() => _AddVariantBodyState();
}

class _AddVariantBodyState extends State<_AddVariantBody> {
  String? _colorKey;
  int? _sizeId;
  int? _unitId;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _unitId = widget.cubit.state.selectedUnitId;
  }

  Widget _choice<T>(
    AppKey title,
    List<AppChipOption<T>> options,
    T? value,
    ValueChanged<T?> onChange,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: context.ui.spacing.xs,
    children: [
      AppText(title),
      AppChipSelect<T>(
        small: true,
        multiple: false,
        options: options,
        selected: value == null ? <T>{} : {value},
        onChanged: (next) => setState(() {
          _failed = false;
          onChange(next.firstOrNull);
        }),
      ),
    ],
  );

  void _add() {
    final cubit = widget.cubit;
    cubit.selectColorForNew(_colorKey);
    cubit.selectSizeForNew(_sizeId);
    if (_unitId != cubit.state.selectedUnitId) cubit.selectUnitForNew(_unitId);
    if (cubit.addSelectedVariant()) {
      widget.onClose();
    } else {
      setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<VariantsSectionCubit, VariantsSectionState>(
        bloc: widget.cubit,
        builder: (context, state) => AppDetailsPanel(
          titleKey: SalesUnitsKeys.addNewVariant,
          closeLabelKey: SalesUnitsKeys.panelClose,
          onClose: widget.onClose,
          flexibleBody: true,
          footer: AppButton(
            SalesUnitsKeys.addNewVariant,
            size: AppButtonSize.small,
            onPressed:
                _colorKey == null ||
                    _sizeId == null ||
                    state.requiresVariantOptionValues ||
                    state.status != VariantsLoadStatus.ready
                ? null
                : _add,
          ),
          child: SingleChildScrollView(
            primary: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: context.ui.spacing.sm,
              children: [
                _choice(
                  SalesUnitsKeys.colorColumn,
                  [
                    for (final color in state.colors)
                      AppChipOption(value: color.key, label: color.name),
                  ],
                  _colorKey,
                  (value) => _colorKey = value,
                ),
                _choice(
                  SalesUnitsKeys.sizeColumn,
                  [
                    for (final size in state.sizes)
                      AppChipOption(value: size.id, label: size.name),
                  ],
                  _sizeId,
                  (value) => _sizeId = value,
                ),
                _choice(
                  SalesUnitsKeys.unitColumn,
                  [
                    for (final unit in state.units)
                      AppChipOption(value: unit.id, label: unit.name),
                  ],
                  _unitId,
                  (value) => _unitId = value,
                ),
                const AppText(SalesUnitsKeys.draftSaveNotice),
                if (_failed) const AppText(SalesUnitsKeys.addVariantFailed),
              ],
            ),
          ),
        ),
      );
}
