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
    this.catalogFirst = false,
    this.compactMode,
    this.mobileCatalogAction,
    this.settlementDetails,
  });

  static const double wideBreakpoint = 900;

  final Widget header;
  final Widget cart;
  final Widget summary;
  final Widget? scanInput;
  final Widget? cartHeader;
  final Widget? catalog;
  final Widget? mobileCatalogAction;

  /// Put the catalog at the reading start and the basket at the trailing edge.
  final bool catalogFirst;

  /// Allows the host to use the same pane breakpoint for layout and shortcuts.
  final bool? compactMode;

  /// On a wide document, mounts scrollable settlement details beside the cart
  /// while keeping [summary] fixed below them. The caller supplies these
  /// details in the main scroll instead when the document pane is compact.
  final Widget? settlementDetails;

  /// Uses the available window width, including landscape cashier terminals.
  static bool compact(BuildContext context) =>
      ScreenEngine.screenWidth(context) < wideBreakpoint;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: context.ui.padding.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            if (scanInput != null) ...[
              context.ui.spacing.gap(AppSpacing.xs),
              scanInput!,
            ],
            context.ui.spacing.gap(AppSpacing.xs),
            Expanded(
              child: LayoutBuilder(
                builder: (context, _) {
                  if (settlementDetails case final details?) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (cartHeader != null) cartHeader!,
                              Expanded(child: cart),
                            ],
                          ),
                        ),
                        context.ui.spacing.gap(
                          AppSpacing.sm,
                          axis: Axis.horizontal,
                        ),
                        const VerticalDivider(),
                        SizedBox(
                          width: AppComponentSize.posBasketWidth.of(context),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: details),
                              summary,
                            ],
                          ),
                        ),
                      ],
                    );
                  }
                  final isCompact = compactMode ?? compact(context);
                  if (catalog == null || isCompact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (mobileCatalogAction != null) ...[
                          mobileCatalogAction!,
                          context.ui.spacing.gap(AppSpacing.xs),
                        ],
                        if (cartHeader != null) ...[
                          cartHeader!,
                          context.ui.spacing.gap(AppSpacing.xs),
                        ],
                        Expanded(child: cart),
                        context.ui.spacing.gap(AppSpacing.xs),
                        summary,
                      ],
                    );
                  }
                  final basket = SizedBox(
                    width: AppComponentSize.posBasketWidth.of(context),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (cartHeader != null) ...[
                          cartHeader!,
                          context.ui.spacing.gap(AppSpacing.xs),
                        ],
                        Expanded(child: cart),
                        context.ui.spacing.gap(AppSpacing.xs),
                        summary,
                      ],
                    ),
                  );
                  final products = Expanded(child: catalog!);
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      catalogFirst ? products : basket,
                      context.ui.spacing.gap(
                        AppSpacing.sm,
                        axis: Axis.horizontal,
                      ),
                      if (!catalogFirst) const VerticalDivider(),
                      catalogFirst ? basket : products,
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
