import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:flutter/material.dart';

import '../localization/portal_keys.dart';
import '../widgets/product_card.dart';

class PortalProductPage extends StatelessWidget {
  const PortalProductPage({
    super.key,
    required this.name,
    required this.onBack,
    required this.colors,
    required this.sizes,
    required this.onColor,
    required this.onSize,
    this.images = const [],
    this.brand,
    this.color,
    this.size,
    this.stock,
    this.price,
    this.fields = const [],
    this.onOtherBranches,
    this.onAdd,
    this.saving = false,
  });

  final String name;
  final String? brand;
  final List<String> images;
  final List<AppChipOption<int>> colors, sizes;
  final int? color, size;
  final ValueChanged<int?> onColor, onSize;
  final List<AppDetailField> fields;
  final PortalPrice? price;
  final PortalStockBadge? stock;
  final VoidCallback onBack;
  final VoidCallback? onOtherBranches, onAdd;
  final bool saving;

  Set<int> _selection(int? value) => {?value};

  Widget _choices(BuildContext context, bool wide) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: context.ui.spacing.sm,
    children: [
      if (colors.isNotEmpty) ...[
        const AppText(PortalKeys.color),
        AppChipSelect<int>(
          options: colors,
          selected: _selection(color),
          multiple: false,
          enabled: !saving,
          onChanged: (ids) => onColor(ids.firstOrNull),
        ),
      ],
      if (sizes.isNotEmpty) ...[
        const AppText(PortalKeys.size),
        AppChipSelect<int>(
          options: sizes,
          selected: _selection(size),
          multiple: false,
          enabled: !saving,
          onChanged: (ids) => onSize(ids.firstOrNull),
        ),
      ],
      ?stock,
      if (onOtherBranches != null)
        AppButton(
          PortalKeys.other,
          onPressed: onOtherBranches,
          variant: AppButtonVariant.outlined,
        ),
      if (wide && onAdd != null) _add(),
    ],
  );

  Widget _add() => AppButton(
    PortalKeys.add,
    isLoading: saving,
    onPressed: saving ? null : onAdd,
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide =
          !ScreenEngine.isMobile(context) &&
          constraints.maxWidth >= AppFieldWidth.medium.of(context) * 2;
      final gallery = _Gallery(
        key: ValueKey((name, color)),
        name: name,
        images: images,
      );
      return Column(
        children: [
          Expanded(
            child: DetailPageTemplate(
              titleKey: PortalKeys.product,
              breadcrumb: AppBreadcrumb(
                items: [
                  AppBreadcrumbItem(label: PortalKeys.catalog, onTap: onBack),
                  const AppBreadcrumbItem(label: PortalKeys.product),
                ],
              ),
              detailHeader: AppDetailHeader(
                titleKey: PortalKeys.product,
                identity: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText.raw(name, type: AppTextType.titleLarge),
                    if (brand?.isNotEmpty == true) AppText.raw(brand!),
                  ],
                ),
                amount: price,
              ),
              sections: [
                AppPageSection(
                  children: [
                    if (wide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: context.ui.spacing.md,
                        children: [
                          Expanded(child: gallery),
                          Expanded(child: _choices(context, true)),
                        ],
                      )
                    else ...[
                      gallery,
                      _choices(context, false),
                    ],
                  ],
                ),
                if (fields.isNotEmpty)
                  AppPageSection(children: [AppDetailFields(fields: fields)]),
              ],
            ),
          ),
          if (!wide && onAdd != null)
            SafeArea(
              top: false,
              child: Padding(
                padding: context.ui.padding.all(AppSpacing.sm),
                child: _add(),
              ),
            ),
        ],
      );
    },
  );
}

class _Gallery extends StatefulWidget {
  const _Gallery({super.key, required this.name, required this.images});
  final String name;
  final List<String> images;

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    final urls = widget.images;
    final active = index < urls.length ? index : 0;
    return Column(
      children: [
        PortalPhoto(name: widget.name, url: urls.isEmpty ? null : urls[active]),
        if (urls.length > 1)
          AppChipSelect<int>(
            multiple: false,
            selected: {active},
            options: [
              for (var i = 0; i < urls.length; i++)
                AppChipOption(
                  value: i,
                  label: PortalKeys.image.tr(
                    context: context,
                    namedArgs: {'index': '${i + 1}', 'count': '${urls.length}'},
                  ),
                ),
            ],
            onChanged: (ids) {
              if (ids.isNotEmpty) setState(() => index = ids.first);
            },
          ),
      ],
    );
  }
}
