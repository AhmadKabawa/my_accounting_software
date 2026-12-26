import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';

/// Full-screen transaction workspace. The cart body may scroll, but its
/// header and settlement action remain outside the scroll region.
class PosLayout extends StatelessWidget {
  const PosLayout({super.key,required this.header,required this.cart,
    required this.summary,this.catalog,this.mobileCatalogAction});
  final Widget header,cart,summary;
  final Widget? catalog,mobileCatalogAction;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: EdgeInsets.all(context.ui.spacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            context.ui.spacing.gap(AppSpacing.sm),
            Expanded(child: LayoutBuilder(builder:(context,constraints) {
              if(catalog==null || context.ui.screen.isMobile) {
                return Column(children:[
                  if(mobileCatalogAction!=null) mobileCatalogAction!,
                  Expanded(child:cart),
                ]);
              }
              return Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                Expanded(child:cart),
                context.ui.spacing.gap(AppSpacing.sm,axis:Axis.horizontal),
                const VerticalDivider(),
                Expanded(child:catalog!),
              ]);
            })),
            const Divider(),
            summary,
          ],
        ),
      ),
    ),
  );
}
