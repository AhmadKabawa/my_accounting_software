import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_dropdown_menu/app_dropdown_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_menu/app_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/barcode_format.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_count_label.dart';

class BarcodeVariantCard extends StatelessWidget {
  const BarcodeVariantCard({
    super.key,
    required this.section,
    required this.variant,
    required this.readOnly,
    required this.controller,
    required this.barcodeType,
    required this.isManualType,
    required this.barcodeTypes,
    required this.onBarcodeTypeChanged,
    required this.onBarcodeChanged,
    required this.onAddFactory,
    required this.onGenerateInternal,
    this.errorKey,
  });

  final ProductBarcodesSection section;
  final ProductBarcodeVariant variant;
  final bool readOnly;
  final TextEditingController controller;
  final String barcodeType;
  final bool isManualType;
  final List<String> barcodeTypes;
  final ValueChanged<String> onBarcodeTypeChanged;
  final ValueChanged<String> onBarcodeChanged;
  final Future<bool> Function() onAddFactory;
  final VoidCallback onGenerateInternal;
  final AppKey? errorKey;

  @override
  Widget build(BuildContext context) {
    final entries = section.entries
        .where((entry) => entry.variantId == variant.id)
        .toList(growable: false);
    return Padding(
      padding: EdgeInsets.only(bottom: context.ui.spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText.raw(variant.sku, type: AppTextType.titleSmall),
          SizedBox(height: context.ui.spacing.xs),
          BarcodeCountLabel(
            count: entries.where((entry) => entry.isActive).length,
          ),
          if (!variant.isActive)
            const AppBadge(
              label: ProductBarcodesKeys.inactiveVariant,
              tone: AppBadgeTone.warning,
              size: AppBadgeSize.small,
            ),
          SizedBox(height: context.ui.spacing.xs),
          for (final entry in entries) _entry(context, entry),
          if (entries.isEmpty) const AppText(ProductBarcodesKeys.noBarcodes),
          if (!readOnly) ...[
            SizedBox(height: context.ui.spacing.sm),
            Wrap(
              spacing: context.ui.spacing.sm,
              runSpacing: context.ui.spacing.sm,
              children: [
                AppButton(
                  ProductBarcodesKeys.addFactoryBarcode,
                  size: AppButtonSize.small,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => _openFactoryDialog(context),
                ),
                AppButton(
                  ProductBarcodesKeys.generateInternalBarcode,
                  size: AppButtonSize.small,
                  variant: AppButtonVariant.secondary,
                  onPressed: entries.any(
                    (entry) => entry.source == 'internal' && entry.isActive,
                  )
                      ? null
                      : onGenerateInternal,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }


  Future<void> _openFactoryDialog(BuildContext context) async {
    var localError = errorKey;
    var selectedType = barcodeType;
    var manualType = isManualType;
    String? ownerSku = section.lastDuplicateOwner?.sku;
    await showAppFormDialog<void>(
      context,
      (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AppFormDialog(
          titleKey: ProductBarcodesKeys.addFactoryBarcodeTitle,
          subtitleKey: ProductBarcodesKeys.addFactoryBarcodeDescription,
          saveLabelKey: ProductBarcodesKeys.addFactoryBarcode,
          isEditing: false,
          dirty: false,
          requireDirtyToSave: false,
          onSave: () async {
            final value = BarcodeFormat.normalize(controller.text);
            if (value.isEmpty) {
              setDialogState(() => localError = ProductBarcodesKeys.invalidBarcode);
              return;
            }
            if (!BarcodeFormat.hasValidCheckDigit(value, barcodeType: selectedType)) {
              setDialogState(() => localError = ProductBarcodesKeys.invalidCheckDigit);
              return;
            }
            if (section.entries.any(
              (entry) => entry.isActive && entry.barcode == value,
            )) {
              setDialogState(() => localError = ProductBarcodesKeys.duplicateBarcode);
              return;
            }
            final added = await onAddFactory();
            if (!dialogContext.mounted) return;
            if (added) {
              Navigator.of(dialogContext).pop();
            } else {
              setDialogState(() {
                localError = section.lastLookupFailed
                    ? ProductBarcodesKeys.barcodeLookupFailed
                    : ProductBarcodesKeys.duplicateBarcode;
                ownerSku = section.lastDuplicateOwner?.sku;
              });
            }
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (localError != null)
                InlineBanner(
                  messageKey: localError!,
                  variant: InlineBannerVariant.error,
                ),
              AppTextField(
                controller: controller,
                labelKey: ProductBarcodesKeys.factoryBarcodeLabel,
                textDirection: TextDirection.ltr,
                onChanged: (value) {
                  onBarcodeChanged(value);
                  setDialogState(() {
                    ownerSku = null;
                    final normalized = BarcodeFormat.normalize(value);
                    localError = normalized.isNotEmpty &&
                            !BarcodeFormat.hasValidCheckDigit(
                              normalized,
                              barcodeType: selectedType,
                            )
                        ? ProductBarcodesKeys.invalidCheckDigit
                        : null;
                  });
                },
                validator: (_) => localError?.tr(context: context),
              ),
              SizedBox(height: context.ui.spacing.sm),
              AppDropdownMenu(
                minWidth: AppComponentSize.pageSizeControlWidth,
                anchorBuilder: (context, toggle, open) => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppText.raw(selectedType, type: AppTextType.labelMedium),
                    AppIconButton(
                      AppIcons.expand,
                      tooltipKey: ProductBarcodesKeys.manualTypeOverride,
                      onPressed: toggle,
                      variant: open
                          ? AppButtonVariant.secondary
                          : AppButtonVariant.text,
                      size: AppButtonSize.small,
                    ),
                  ],
                ),
                children: [
                  for (final type in barcodeTypes)
                    AppDropdownItem.raw(
                      label: type,
                      selected: type == selectedType,
                      onPressed: () {
                        selectedType = type;
                        manualType = true;
                        onBarcodeTypeChanged(type);
                        setDialogState(() {
                          final normalized = BarcodeFormat.normalize(controller.text);
                          localError = normalized.isNotEmpty &&
                                  !BarcodeFormat.hasValidCheckDigit(
                                    normalized,
                                    barcodeType: selectedType,
                                  )
                              ? ProductBarcodesKeys.invalidCheckDigit
                              : null;
                        });
                      },
                    ),
                ],
              ),
              if (ownerSku != null) ...[
                SizedBox(height: context.ui.spacing.xs),
                AppText.raw(
                  ProductBarcodesKeys.barcodeOwnerSku.tr(
                    context: context,
                    namedArgs: {'sku': ownerSku!},
                  ),
                  type: AppTextType.bodySmall,
                ),
              ],
              SizedBox(height: context.ui.spacing.xs),
              AppText(
                manualType
                    ? ProductBarcodesKeys.manualTypeOverride
                    : ProductBarcodesKeys.detectedTypeLabel,
                type: AppTextType.bodySmall,
                color: context.ui.theme.colors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
      sheetOnTablet: true,
    );
  }

  Widget _entry(BuildContext context, ProductBarcodeEntry entry) {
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
