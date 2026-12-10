import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_divider/app_divider.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';

/// Reusable accessible disclosure container.
///
/// The owner supplies the header and content; Core owns the toggle semantics,
/// animation, spacing tokens, and expand/collapse affordance.
class AppCollapsible extends StatefulWidget {
  const AppCollapsible({
    super.key,
    required this.header,
    required this.child,
    this.initiallyExpanded = false,
    this.enabled = true,
    this.showDivider = true,
  });

  final Widget header;
  final Widget child;
  final bool initiallyExpanded;
  final bool enabled;
  final bool showDivider;

  @override
  State<AppCollapsible> createState() => _AppCollapsibleState();
}

class _AppCollapsibleState extends State<AppCollapsible> {
  late bool _expanded = widget.initiallyExpanded;

  @override
  void didUpdateWidget(covariant AppCollapsible oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initiallyExpanded != widget.initiallyExpanded) {
      _expanded = widget.initiallyExpanded;
    }
  }

  void _toggle() {
    if (!widget.enabled) return;
    setState(() => _expanded = !_expanded);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        button: true,
        expanded: _expanded,
        enabled: widget.enabled,
        child: InkWell(
          onTap: widget.enabled ? _toggle : null,
          borderRadius: BorderRadius.circular(AppRadius.md.of(context)),
          child: Padding(
            padding: context.ui.padding.all(AppSpacing.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: widget.header),
                context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
                AppIcon(
                  _expanded ? AppIcons.collapse : AppIcons.expand,
                  size: AppIconSize.sm,
                  tone: AppIconTone.neutral,
                ),
              ],
            ),
          ),
        ),
      ),
      AnimatedSize(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeInOut,
        alignment: Alignment.topCenter,
        child: _expanded
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.showDivider) const AppDivider(),
                  Padding(
                    padding: context.ui.padding.all(AppSpacing.sm),
                    child: widget.child,
                  ),
                ],
              )
            : const SizedBox.shrink(),
      ),
    ],
  );
}
