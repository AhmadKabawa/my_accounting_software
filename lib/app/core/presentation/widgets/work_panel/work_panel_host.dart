import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/work_panel_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'work_panel_controller.dart';

/// Docked layout shared by task surfaces and legacy detail panels. The actual
/// parent's width/height is authoritative; never uses window height for the cap.
class WorkPanelHost extends StatelessWidget {
  const WorkPanelHost({
    super.key,
    required this.content,
    this.panel,
    this.controller,
    this.availableHeight,
  });

  final Widget content;
  final Widget? panel;
  final WorkPanelController<Object?>? controller;
  final double? availableHeight;

  static double _token(BuildContext context, AppComponentSize token) =>
      context.ui.size.width(token, mode: ResponsiveMode.adaptiveOnly);

  static bool canDock(BuildContext context, double width) {
    if (context.ui.screen.isMobile) return false;
    final minimum = _token(context, AppComponentSize.workPanelMinContent);
    final required =
        minimum +
        _token(context, AppComponentSize.workPanelCompact) +
        context.ui.spacing.md;
    return width >= required &&
        (!context.ui.screen.isTablet ||
            width * AppComponentSize.workPanelTabletFraction >=
                _token(context, AppComponentSize.workPanelCompact));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller ?? _emptyNotifier,
    builder: (context, _) => LayoutBuilder(
      builder: (context, constraints) {
        if (panel == null) return content;
        final cap = _token(context, AppComponentSize.workPanelMaxHeight);
        final maxHeight = math.min(
          cap,
          math.min(constraints.maxHeight, availableHeight ?? double.infinity),
        );
        final dock = canDock(context, constraints.maxWidth);
        if (controller?.maximized == true || !dock) {
          return ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: panel!,
          );
        }
        final minWidth = _token(context, AppComponentSize.workPanelCompact);
        final maxWidth = math.min(
          _token(context, AppComponentSize.workPanelWide),
          constraints.maxWidth -
              _token(context, AppComponentSize.workPanelMinContent) -
              context.ui.spacing.md,
        );
        final tabletWidth =
            constraints.maxWidth * AppComponentSize.workPanelTabletFraction;
        final preferred = context.ui.screen.isTablet
            ? tabletWidth
            : controller?.customWidth ??
                  _token(context, switch (controller?.width) {
                    WorkPanelWidth.compact => AppComponentSize.workPanelCompact,
                    WorkPanelWidth.wide => AppComponentSize.workPanelWide,
                    _ => AppComponentSize.workPanelNormal,
                  });
        final width = preferred.clamp(minWidth, maxWidth).toDouble();
        final direction = Directionality.of(context);
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: content),
            if (controller != null && context.ui.screen.isDesktop)
              Semantics(
                label: WorkPanelKeys.resize.tr(context: context),
                child: MouseRegion(
                  cursor: SystemMouseCursors.resizeColumn,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragUpdate: (event) => controller!.resize(
                      (width +
                              (direction == TextDirection.ltr
                                  ? -event.delta.dx
                                  : event.delta.dx))
                          .clamp(minWidth, maxWidth)
                          .toDouble(),
                    ),
                    onHorizontalDragEnd: (_) => controller!.persistWidth(),
                    child: SizedBox(
                      width: _token(
                        context,
                        AppComponentSize.workPanelResizeHandle,
                      ),
                      height: _token(context, AppComponentSize.medium),
                      child: Center(
                        child: VerticalDivider(
                          color: context.ui.theme.colors.outline,
                        ),
                      ),
                    ),
                  ),
                ),
              )
            else
              context.ui.spacing.gap(AppSpacing.md),
            SizedBox(
              width: width,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxHeight),
                child: panel,
              ),
            ),
          ],
        );
      },
    ),
  );

  static final _emptyNotifier = ChangeNotifier();

  /// The caller can disable gestures for a dirty legacy editor. New panels
  /// should use panel-local dirty state and keep a visible close action.
  static Future<T?> showSheet<T>(
    BuildContext context, {
    required WidgetBuilder builder,
    bool allowDismiss = true,
    bool? allowDrag,
    bool isScrollControlled = true,
  }) => showModalBottomSheet<T>(
    context: context,
    useSafeArea: true,
    isScrollControlled: isScrollControlled,
    isDismissible: allowDismiss,
    enableDrag: allowDrag ?? allowDismiss,
    builder: (context) => LayoutBuilder(
      builder: (context, constraints) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: math.min(
            constraints.maxHeight,
            _token(context, AppComponentSize.workPanelMaxHeight),
          ),
        ),
        child: builder(context),
      ),
    ),
  );
}
