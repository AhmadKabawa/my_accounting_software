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
    required this.previewOpen,
    required this.preview,
    this.editor,
  });

  final Widget content;
  final ValueNotifier<bool> collapsed;
  final ValueNotifier<bool> previewOpen;
  final Widget preview;

  /// Takes the preview's place while a task is open, even when folded.
  final Widget? editor;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: previewOpen,
    builder: (context, isOpen, _) => ValueListenableBuilder<bool>(
      valueListenable: collapsed,
      builder: (context, hidden, _) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: content),
          SizedBox(width: context.ui.spacing.lg),
          _side(context, hidden, isOpen),
        ],
      ),
    ),
  );

  Widget _side(BuildContext context, bool hidden, bool isOpen) {
    final width = context.ui.size.width(
      AppComponentSize.salesUnitsPanelWidth,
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
    final showToggle = !isOpen || hidden;
    final toggle = AppIconButton(
      showToggle ? AppIcons.visibility : AppIcons.visibilityOff,
      tooltipKey: showToggle
          ? SalesUnitsKeys.showPreview
          : SalesUnitsKeys.hidePreview,
      onPressed: () {
        if (!isOpen) {
          previewOpen.value = true;
          collapsed.value = false;
        } else {
          collapsed.value = !hidden;
        }
      },
    );
    if (!isOpen || hidden) return toggle;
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
