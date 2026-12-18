part of 'product_pricing_rules_management_section.dart';

class _RuleLinkPanel extends StatefulWidget {
  const _RuleLinkPanel({
    required this.rule,
    required this.onCancel,
    required this.onConfirm,
  });

  final PricingRule rule;
  final VoidCallback onCancel;
  final Future<bool> Function(BuildContext) onConfirm;

  @override
  State<_RuleLinkPanel> createState() => _RuleLinkPanelState();
}

class _RuleLinkPanelState extends State<_RuleLinkPanel> {
  bool _busy = false;

  Future<void> _confirm() async {
    setState(() => _busy = true);
    final linked = await widget.onConfirm(context);
    if (!mounted) return;
    if (linked) {
      widget.onCancel();
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AppDetailsPanel(
    titleKey: PricingRulesKeys.confirmLink,
    closeLabelKey: SalesUnitsKeys.panelClose,
    onClose: () {
      if (!_busy) widget.onCancel();
    },
    footer: AppButton(
      CommonKeys.confirm,
      size: AppButtonSize.small,
      isLoading: _busy,
      onPressed: _busy ? null : _confirm,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.sm,
      children: [
        AppText.raw(widget.rule.name, type: SalesUnitsTextStyles.cellTitle),
        AppText.raw(
          PricingRulesKeys.sharedRuleImpact.tr(
            context: context,
            namedArgs: {'count': widget.rule.targets.length.toString()},
          ),
          type: SalesUnitsTextStyles.description,
        ),
      ],
    ),
  );
}
