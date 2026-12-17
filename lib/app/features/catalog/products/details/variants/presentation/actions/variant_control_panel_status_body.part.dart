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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_nextActive == null) ...[
          AppButton(
            SalesUnitsKeys.bulkActivate,
            onPressed: widget.onActivate == null
                ? null
                : () => setState(() => _nextActive = true),
          ),
          AppButton(
            SalesUnitsKeys.bulkDeactivate,
            onPressed: widget.onDeactivate == null
                ? null
                : () => setState(() => _nextActive = false),
          ),
        ] else ...[
          AppText.raw(
            SalesUnitsPanelKeys.statusChangeImpact.tr(
              context: context,
              namedArgs: {
                'count': widget.count.toString(),
                'status': (_nextActive!
                    ? SalesUnitsKeys.bulkActivate
                    : SalesUnitsKeys.bulkDeactivate).tr(context: context),
              },
            ),
          ),
          const AppText(SalesUnitsKeys.draftSaveNotice),
          Wrap(
            spacing: context.ui.spacing.sm,
            children: [
              AppButton(
                SalesUnitsPanelKeys.back,
                variant: AppButtonVariant.outlined,
                onPressed: () => setState(() => _nextActive = null),
              ),
              AppButton(
                SalesUnitsKeys.panelRun,
                onPressed: action,
              ),
            ],
          ),
        ],
      ],
    );
  }
}
