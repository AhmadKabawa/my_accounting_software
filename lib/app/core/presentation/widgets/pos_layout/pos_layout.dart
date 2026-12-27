import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';

/// Full-screen cashier workspace with a fixed settlement area.
class PosLayout extends StatelessWidget {
  const PosLayout({
    super.key,
    required this.header,
    required this.cart,
    required this.summary,
    this.scanInput,
    this.cartHeader,
    this.catalog,
    this.mobileCatalogAction,
  });

  static const double wideBreakpoint = 900;

  final Widget header;
  final Widget cart;
  final Widget summary;
  final Widget? scanInput;
  final Widget? cartHeader;
  final Widget? catalog;
  final Widget? mobileCatalogAction;

  /// Uses the available window width, including landscape cashier terminals.
  static bool compact(BuildContext context) =>
      ScreenEngine.screenWidth(context) < wideBreakpoint;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: context.ui.padding.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            if (scanInput != null) ...[
              context.ui.spacing.gap(AppSpacing.md),
              scanInput!,
            ],
            context.ui.spacing.gap(AppSpacing.md),
            Expanded(
              child: LayoutBuilder(
                builder: (context, _) {
                  final isCompact = compact(context);
                  if (catalog == null || isCompact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (mobileCatalogAction != null) ...[
                          mobileCatalogAction!,
                          context.ui.spacing.gap(AppSpacing.sm),
                        ],
                        if (cartHeader != null) ...[
                          cartHeader!,
                          context.ui.spacing.gap(AppSpacing.sm),
                        ],
                        Expanded(child: cart),
                        context.ui.spacing.gap(AppSpacing.sm),
                        const Divider(),
                        context.ui.spacing.gap(AppSpacing.sm),
                        summary,
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: AppComponentSize.posBasketWidth.of(context),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (cartHeader != null) ...[
                              cartHeader!,
                              context.ui.spacing.gap(AppSpacing.sm),
                            ],
                            Expanded(child: cart),
                            context.ui.spacing.gap(AppSpacing.sm),
                            const Divider(),
                            context.ui.spacing.gap(AppSpacing.sm),
                            summary,
                          ],
                        ),
                      ),
                      context.ui.spacing.gap(
                        AppSpacing.sm,
                        axis: Axis.horizontal,
                      ),
                      const VerticalDivider(),
                      Expanded(child: catalog!),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

