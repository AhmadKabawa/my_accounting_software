import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:flutter/material.dart';

import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_color_swatch/app_color_swatch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';

import '../localization/portal_keys.dart';
import '../widgets/product_card.dart';
import '../widgets/product_gallery.dart';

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
    this.category,
    this.model,
    this.description,
    this.codes = const [],
    this.composition = const [],
    this.hex = const {},
    this.alt = const {},
    this.related,
    this.onCustomer,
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
  final String? brand, category, model, description;
  final List<AppDetailField> codes, composition;
  final Map<int, String?> hex;
  final Map<String, String> alt;
  final Widget? related;
  final VoidCallback? onCustomer;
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

  Widget _identity(BuildContext context) {
    final theme = Theme.of(context).colorScheme;
    return Column(
      spacing: context.ui.spacing.sm,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (brand != null || category != null)
          Wrap(
            spacing: context.ui.spacing.sm,
            runSpacing: context.ui.spacing.xs,
            children: [
              if (brand != null)
                AppText.raw(brand!, type: AppTextType.titleSmall, color: theme.primary),
              if (category != null)
                AppText.raw(category!, type: AppTextType.bodyMedium, color: theme.onSurfaceVariant),
            ],
          ),
        Semantics(
          header: true,
          child: AppText.raw(name, type: AppTextType.headlineSmall),
        ),
        if (model != null)
          Wrap(
            spacing: context.ui.spacing.xs,
            children: [
              const AppText(PortalKeys.model, type: AppTextType.labelMedium),
              AppText.raw(model!, type: AppTextType.docCode),
            ],
          ),
        if (price != null || stock != null)
          Wrap(
            spacing: context.ui.spacing.md,
            runSpacing: context.ui.spacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [?price, ?stock],
          ),
      ],
    );
  }

  Widget _colors(BuildContext context) => Wrap(
    spacing: context.ui.spacing.sm,
    runSpacing: context.ui.spacing.sm,
    children: [
      for (final item in colors)
        AppCard(
          selected: color == item.value,
          padding: AppSpacing.sm,
          onTap: saving || !item.enabled
              ? null
              : () => onColor(color == item.value ? null : item.value),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: context.ui.spacing.xs,
            children: [
              if (hex[item.value] != null) AppColorSwatch(hex: hex[item.value]),
              Flexible(child: AppText.raw(item.label, type: AppTextType.labelLarge)),
              if (color == item.value)
                const AppIcon(AppIcons.check, size: AppIconSize.sm),
            ],
          ),
        ),
    ],
  );

  Widget _choices(BuildContext context, bool dock) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: context.ui.spacing.sm,
    children: [
      if (colors.isNotEmpty) ...[
        const AppText(PortalKeys.color, type: AppTextType.titleMedium),
        _colors(context),
      ],
      if (sizes.isNotEmpty) ...[
        const AppText(PortalKeys.size, type: AppTextType.titleMedium),
        AppChipSelect<int>(
          options: sizes,
          selected: {?size},
          multiple: false,
          enabled: !saving,
          onChanged: (ids) => onSize(ids.firstOrNull),
        ),
        if (color == null && colors.isNotEmpty && sizes.every((s) => !s.enabled))
          const AppText(PortalKeys.chooseColor)
        else if (sizes.any((s) => !s.enabled))
          const AppText(PortalKeys.unavailableSize, type: AppTextType.bodySmall)
        else if (size == null)
          const AppText(PortalKeys.chooseSize, type: AppTextType.bodySmall),
      ],
      if (codes.isNotEmpty)
        Wrap(
          spacing: context.ui.spacing.mdLg,
          runSpacing: context.ui.spacing.sm,
          children: [
            for (final code in codes)
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(code.label, type: AppTextType.labelMedium),
                  code.value,
                ],
              ),
          ],
        ),
      if (onOtherBranches != null || (!dock && onAdd != null))
        AppButtonGroup(
          buttons: [
            if (!dock && onAdd != null) _add(),
            if (onOtherBranches != null)
              AppButton(
                PortalKeys.other,
                onPressed: onOtherBranches,
                variant: AppButtonVariant.outlined,
              ),
          ],
        ),
    ],
  );

  AppButton _add({bool expand = false}) => AppButton(
    PortalKeys.add,
    icon: AppIcons.purchase,
    expand: expand,
    isLoading: saving,
    onPressed: saving ? null : onAdd,
  );

  Widget _overview(BuildContext context, bool dock) => LayoutBuilder(
    builder: (context, pane) {
      final gap = context.ui.spacing.mdLg;
      final split = pane.maxWidth >=
          AppFieldWidth.medium.of(context) + AppFieldWidth.small.of(context) + gap;
      final roomy = pane.maxWidth >= ScreenEngine.compactContentBreakpoint;
      final gallery = ProductGallery(
        key: ValueKey((name, color)),
        name: name,
        urls: images,
        alt: alt,
        rail: roomy,
      );
      final choices = _choices(context, dock);
      if (!split) {
        return Column(
          spacing: gap,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [_identity(context), gallery, choices],
        );
      }
      return Row(
        spacing: gap,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: roomy ? 6 : 5, child: gallery),
          Expanded(
            flex: 5,
            child: Column(
              spacing: context.ui.spacing.md,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _identity(context),
                if (colors.isNotEmpty || sizes.isNotEmpty) const Divider(),
                choices,
              ],
            ),
          ),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final dock = constraints.maxWidth < AppFieldWidth.medium.of(context) * 2;
      return Column(
        children: [
          Expanded(
            child: DetailPageTemplate(
              titleKey: PortalKeys.product,
              breadcrumb: AppBreadcrumb(
                items: [
                  AppBreadcrumbItem(label: PortalKeys.catalog, onTap: onBack),
                  AppBreadcrumbItem.text(label: name),
                ],
              ),
              detailHeader: AppDetailHeader(
                titleKey: PortalKeys.product,
                status: onCustomer == null
                    ? null
                    : AppButton(
                        PortalKeys.customerView,
                        variant: AppButtonVariant.outlined,
                        icon: AppIcons.visibility,
                        onPressed: onCustomer,
                      ),
                identity: _overview(context, dock),
              ),
              sections: [
                if (description?.isNotEmpty == true)
                  AppPageSection(
                    titleKey: PortalKeys.description,
                    children: [AppText.raw(description!, type: AppTextType.bodyLarge)],
                  ),
                if (fields.isNotEmpty)
                  AppPageSection(
                    titleKey: PortalKeys.specifications,
                    children: [AppDetailFields(fields: fields)],
                  ),
                if (composition.isNotEmpty)
                  AppPageSection(
                    titleKey: PortalKeys.construction,
                    children: [AppDetailFields(fields: composition)],
                  ),
                if (related != null)
                  AppPageSection(titleKey: PortalKeys.related, children: [related!]),
              ],
            ),
          ),
          if (dock && onAdd != null)
            SafeArea(
              top: false,
              child: Padding(
                padding: context.ui.padding.all(AppSpacing.sm),
                child: _add(expand: true),
              ),
            ),
        ],
      );
    },
  );
}
