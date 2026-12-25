part of 'variant_control_panel_action.dart';

class _VariantStatusBody extends StatefulWidget {
  const _VariantStatusBody({
    required this.count,
    required this.onActivate,
    required this.onDeactivate,
  });

  final int count;
  final VoidCallback? onActivate;
  final VoidCallback? onDeactivate;

  @override
  State<_VariantStatusBody> createState() => _VariantStatusBodyState();
}

class _VariantStatusBodyState extends State<_VariantStatusBody> {
  bool? _nextActive;

  @override
  Widget build(BuildContext context) {
    final action = _nextActive == true
        ? widget.onActivate
        : _nextActive == false
        ? widget.onDeactivate
        : null;
    return SalesUnitsPanelForm(
      footer: AppButton(
        SalesUnitsKeys.panelRun,
        size: AppButtonSize.small,
        onPressed: action,
      ),
      children: [
        VariantChoiceField<bool>(
          enabled: widget.onActivate != null,
          options: [
            AppChipOption(
              value: true,
              label: SalesUnitsKeys.bulkActivate.tr(context: context),
            ),
            AppChipOption(
              value: false,
              label: SalesUnitsKeys.bulkDeactivate.tr(context: context),
            ),
          ],
          selected: _nextActive,
          onChanged: (value) => setState(() => _nextActive = value),
        ),
        if (_nextActive case final active?) ...[
          AppText.raw(
            SalesUnitsPanelKeys.statusChangeImpact.tr(
              context: context,
              namedArgs: {
                'count': widget.count.toString(),
                'status':
                    (active
                            ? SalesUnitsKeys.bulkActivate
                            : SalesUnitsKeys.bulkDeactivate)
                        .tr(context: context),
              },
            ),
          ),
          const AppText(SalesUnitsKeys.draftSaveNotice),
        ],
      ],
    );
  }
}
