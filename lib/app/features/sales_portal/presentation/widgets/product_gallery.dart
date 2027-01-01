import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_image/app_image.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:flutter/material.dart';

import '../localization/portal_keys.dart';

class ProductGallery extends StatefulWidget {
  const ProductGallery({
    super.key,
    required this.name,
    required this.urls,
    required this.alt,
    required this.rail,
  });

  final String name;
  final List<String> urls;
  final Map<String, String> alt;
  final bool rail;

  @override
  State<ProductGallery> createState() => _ProductGalleryState();
}

class _ProductGalleryState extends State<ProductGallery> {
  final pages = PageController(keepPage: false);
  final strip = ScrollController(keepScrollOffset: false);
  int index = 0;
  bool zoom = false;

  @override
  void dispose() {
    pages.dispose();
    strip.dispose();
    super.dispose();
  }

  String label(int i) => PortalKeys.image.tr(
    context: context,
    namedArgs: {'index': '${i + 1}', 'count': '${widget.urls.length}'},
  );

  void select(int i) {
    setState(() => index = i);
    if (!strip.hasClients) return;
    final step = AppComponentSize.logoPreview.of(context) + context.ui.spacing.sm;
    final offset = i * step - (strip.position.viewportDimension - step) / 2;
    strip.jumpTo(offset.clamp(0.0, strip.position.maxScrollExtent).toDouble());
  }

  Widget thumbnails(bool vertical) {
    final side = AppComponentSize.logoPreview.of(context);
    return SizedBox(
      width: vertical ? side : null,
      height: vertical ? null : side,
      child: ListView.separated(
        controller: strip,
        scrollDirection: vertical ? Axis.vertical : Axis.horizontal,
        itemCount: widget.urls.length,
        separatorBuilder: (_, _) => SizedBox.square(dimension: context.ui.spacing.sm),
        itemBuilder: (_, i) => SizedBox.square(
          dimension: side,
          child: AppCard(
            padding: AppSpacing.xs,
            selected: index == i,
            semanticsLabel: label(i),
            onTap: () {
              if (zoom) setState(() => zoom = false);
              pages.jumpToPage(i);
            },
            child: AppImage.network(widget.urls[i], fit: BoxFit.contain),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final urls = widget.urls;
    final theme = Theme.of(context).colorScheme;
    final gap = context.ui.spacing.sm;
    final rail = widget.rail && urls.length > 1;
    final stage = ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.lg.of(context)),
      child: ColoredBox(
        color: theme.surfaceContainerLow,
        child: urls.isEmpty
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: gap,
                  children: [
                    const AppIcon(AppIcons.image, size: AppIconSize.huge, tone: AppIconTone.neutral),
                    const AppText(PortalKeys.noPhoto, type: AppTextType.bodySmall),
                  ],
                ),
              )
            : Stack(
                fit: StackFit.expand,
                children: [
                  PageView.builder(
                    controller: pages,
                    itemCount: urls.length,
                    onPageChanged: select,
                    physics: zoom ? const NeverScrollableScrollPhysics() : null,
                    itemBuilder: (_, i) {
                      final photo = AppImage.network(
                        urls[i],
                        fit: BoxFit.contain,
                        semanticsLabel: widget.alt[urls[i]] ?? widget.name,
                      );
                      return zoom && index == i
                          ? _ZoomedPhoto(child: photo)
                          : photo;
                    },
                  ),
                  Align(
                    alignment: AlignmentDirectional.topEnd,
                    child: AppCard(
                      padding: AppSpacing.none,
                      child: AppIconButton(
                        zoom ? AppIcons.close : AppIcons.search,
                        tooltipKey: zoom ? PortalKeys.fitPhoto : PortalKeys.zoomPhoto,
                        onPressed: () => setState(() => zoom = !zoom),
                      ),
                    ),
                  ),
                  if (urls.length > 1)
                    Align(
                      alignment: AlignmentDirectional.bottomEnd,
                      child: Padding(
                        padding: context.ui.padding.all(AppSpacing.sm),
                        child: AppCard(
                          padding: AppSpacing.xs,
                          child: AppText.raw(label(index), type: AppTextType.labelSmall),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth -
            (rail ? AppComponentSize.logoPreview.of(context) + gap : 0);
        final height = urls.isEmpty
            ? AppComponentSize.imageDropZoneMinHeight.of(context)
            : width;
        if (rail) {
          return SizedBox(
            height: height,
            child: Row(
              spacing: gap,
              children: [thumbnails(true), Expanded(child: stage)],
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: gap,
          children: [
            SizedBox(height: height, child: stage),
            if (urls.length > 1) thumbnails(false),
          ],
        );
      },
    );
  }
}

class _ZoomedPhoto extends StatefulWidget {
  const _ZoomedPhoto({required this.child});
  final Widget child;

  @override
  State<_ZoomedPhoto> createState() => _ZoomedPhotoState();
}

class _ZoomedPhotoState extends State<_ZoomedPhoto> {
  TransformationController? controller;

  @override
  void dispose() {
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, box) {
      final center = box.biggest.center(Offset.zero);
      controller ??= TransformationController(
        Matrix4.translationValues(-center.dx, -center.dy, 0)
          ..multiply(Matrix4.diagonal3Values(2, 2, 1)),
      );
      return InteractiveViewer(
        transformationController: controller,
        child: widget.child,
      );
    },
  );
}
