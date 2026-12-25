import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';

/// The desktop split shared by every product stage: same width and gap for the
/// preview and for editors. The preview can fold into a thin strip.
class ProductSideRail extends StatelessWidget {
  const ProductSideRail({
    super.key,
    required this.content,
    required this.collapsed,
    required this.preview,
    this.editor,
  });

  final Widget content;
  final ValueNotifier<bool> collapsed;
  final Widget preview;

  /// Takes the preview's place while a task is open, even when folded.
  final Widget? editor;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: collapsed,
    builder: (context, hidden, _) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: content),
        SizedBox(width: context.ui.spacing.lg),
        _side(context, hidden),
      ],
    ),
  );

  Widget _side(BuildContext context, bool hidden) {
    final width = context.ui.size.width(
      AppComponentSize.detailsPanelWidth,
      mode: ResponsiveMode.adaptiveOnly,
    );
    if (editor case final panel?) {
      return SizedBox(
        width: width,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: context.ui.size.width(
              AppComponentSize.workPanelMaxHeight,
              mode: ResponsiveMode.adaptiveOnly,
            ),
          ),
          child: panel,
        ),
      );
    }
    final toggle = AppIconButton(
      hidden ? AppIcons.visibility : AppIcons.visibilityOff,
      tooltipKey: hidden
          ? SalesUnitsKeys.showPreview
          : SalesUnitsKeys.hidePreview,
      onPressed: () => collapsed.value = !hidden,
    );
    if (hidden) return toggle;
    return SizedBox(
      width: width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(alignment: AlignmentDirectional.centerEnd, child: toggle),
          preview,
        ],
      ),
    );
  }
}
