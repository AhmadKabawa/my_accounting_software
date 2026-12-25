part of 'sales_units_control_panel.dart';

class _SalesUnitsFormScope extends InheritedWidget {
  const _SalesUnitsFormScope({required this.leading, required super.child});
  final Widget leading;

  @override
  bool updateShouldNotify(_SalesUnitsFormScope oldWidget) =>
      leading != oldWidget.leading;
}

/// Keeps the task's execution controls visible while its inputs scroll.
class SalesUnitsPanelForm extends StatelessWidget {
  const SalesUnitsPanelForm({super.key, required this.children, this.footer});

  final List<Widget> children;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final leading = context
        .dependOnInheritedWidgetOfExactType<_SalesUnitsFormScope>()
        ?.leading;
    final gap = context.ui.spacing.sm;
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        if (leading != null) ...[
          leading,
          const TaskStepHeader(WorkPanelKeys.stepValue),
        ],
        ...children,
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: gap,
        children: [
          if (constraints.hasBoundedHeight)
            Flexible(child: SingleChildScrollView(primary: false, child: body))
          else
            body,
          if (footer case final footer?) ...[
            Divider(color: context.ui.theme.colors.outlineVariant),
            footer,
          ],
        ],
      ),
    );
  }
}
