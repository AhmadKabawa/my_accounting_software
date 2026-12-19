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
      footer: Wrap(
        spacing: context.ui.spacing.sm,
        children: [
          if (_nextActive == null) ...[
            AppButton(
              SalesUnitsKeys.bulkActivate,
              size: AppButtonSize.small,
              onPressed: widget.onActivate == null
                  ? null
                  : () => setState(() => _nextActive = true),
            ),
            AppButton(
              SalesUnitsKeys.bulkDeactivate,
              size: AppButtonSize.small,
              onPressed: widget.onDeactivate == null
                  ? null
                  : () => setState(() => _nextActive = false),
            ),
          ] else ...[
            AppButton(
              SalesUnitsPanelKeys.back,
              variant: AppButtonVariant.outlined,
              size: AppButtonSize.small,
              onPressed: () => setState(() => _nextActive = null),
            ),
            AppButton(
              SalesUnitsKeys.panelRun,
              size: AppButtonSize.small,
              onPressed: action,
            ),
          ],
        ],
      ),
      children: [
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
