part of 'variant_control_panel_action.dart';

class _VariantChoiceBody<T> extends StatefulWidget {
  const _VariantChoiceBody({required this.options, required this.onApply});
  final List<AppChipOption<T>> options;
  final void Function(T value)? onApply;

  @override
  State<_VariantChoiceBody<T>> createState() => _VariantChoiceBodyState<T>();
}

class _VariantChoiceBodyState<T> extends State<_VariantChoiceBody<T>> {
  T? _selected;

  @override
  Widget build(BuildContext context) => SalesUnitsPanelForm(
    footer: AppButton(
      SalesUnitsKeys.panelRun,
      size: AppButtonSize.small,
      onPressed: _selected == null || widget.onApply == null
          ? null
          : () => widget.onApply!(_selected as T),
    ),
    children: [
      AppChipSelect<T>(
        small: true,
        multiple: false,
        options: widget.options,
        selected: _selected == null ? const {} : {_selected as T},
        onChanged: (next) => setState(() => _selected = next.firstOrNull),
      ),
      const AppText(SalesUnitsKeys.draftSaveNotice),
    ],
  );
}
