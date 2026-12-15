import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_menu/app_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';

class BarcodeVariantEntryRow extends StatelessWidget {
  const BarcodeVariantEntryRow({
    super.key,
    required this.section,
    required this.entry,
    required this.readOnly,
  });

  final ProductBarcodesSection section;
  final ProductBarcodeEntry entry;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final internal = entry.source == 'internal';
    final sourceKey = internal
        ? ProductBarcodesKeys.internalSource
        : ProductBarcodesKeys.factorySource;
    final typeKey = switch (entry.barcodeType.toUpperCase()) {
      'EAN13' => ProductBarcodesKeys.typeEan13,
      'EAN8' => ProductBarcodesKeys.typeEan8,
      'UPC' => ProductBarcodesKeys.typeUpc,
      'UPCE' => ProductBarcodesKeys.typeUpce,
      'ITF14' => ProductBarcodesKeys.typeItf14,
      'CODE39' => ProductBarcodesKeys.typeCode39,
      _ => ProductBarcodesKeys.typeCode128,
    };
    final actions = <AppMenuEntry>[
      if (entry.isActive && !entry.isPrimary)
        AppMenuEntry(
          label: ProductBarcodesKeys.makePrimaryBarcode,
          icon: AppIcons.star,
          onSelected: () => section.setPrimary(
            id: entry.id,
            tempId: entry.tempId,
          ),
        ),
      if (entry.isActive)
        AppMenuEntry(
          label: ProductBarcodesKeys.deactivateBarcode,
          icon: AppIcons.block,
          onSelected: () => section.deactivate(entry.id, entry.tempId),
        ),
    ];
    final foreground = entry.isActive
        ? context.ui.theme.colors.onSurface
        : context.ui.theme.colors.onSurfaceVariant;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: context.ui.spacing.xs),
      child: Wrap(
        spacing: context.ui.spacing.sm,
        runSpacing: context.ui.spacing.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width,
            ),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: entry.generateInternal
                  ? const AppText(ProductBarcodesKeys.pendingGeneration)
                  : AppText.raw(
                      entry.barcode,
                      type: AppTextType.codeMono,
                      color: foreground,
                    ),
            ),
          ),
          AppBadge(
            label: sourceKey,
            tone: internal ? AppBadgeTone.neutral : AppBadgeTone.info,
            size: AppBadgeSize.small,
          ),
          AppBadge(
            label: typeKey,
            tone: AppBadgeTone.neutral,
            size: AppBadgeSize.small,
          ),
          if (entry.isPrimary && entry.isActive)
            const AppBadge(
              label: ProductBarcodesKeys.primaryBarcode,
              tone: AppBadgeTone.success,
              size: AppBadgeSize.small,
            ),
          if (!entry.isActive)
            const AppBadge(
              label: ProductBarcodesKeys.inactiveBarcode,
              tone: AppBadgeTone.warning,
              size: AppBadgeSize.small,
            ),
          if (!readOnly && actions.isNotEmpty)
            AppMenu(
              entries: actions,
              tooltipKey: ProductBarcodesKeys.barcodeActions,
              icon: AppIcons.more,
            ),
        ],
      ),
    );
  }
}
