import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_scan_input/app_scan_input.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/barcode_scan_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcode_scan_keys.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/routing/products_routes.dart';

class BarcodeScanBar extends StatelessWidget {
  const BarcodeScanBar({
    super.key,
    required this.cubit,
    required this.scanService,
    required this.readOnly,
    required this.productId,
    required this.onFoundHere,
    this.onFoundVariant,
    this.searchOnly = false,
  });

  final BarcodeScanCubit cubit;
  final ScanService scanService;
  final bool readOnly;
  final int productId;
  final ValueChanged<String> onFoundHere;
  final ValueChanged<BarcodeFoundHere>? onFoundVariant;
  final bool searchOnly;

  @override
  Widget build(BuildContext context) =>
      BlocListener<BarcodeScanCubit, BarcodeScanState>(
        bloc: cubit,
        listener: (context, state) {
          final outcome = state.outcome;
          if (outcome is BarcodeFoundHere) {
            onFoundHere(outcome.barcode);
            onFoundVariant?.call(outcome);
          }
        },
        child: BlocBuilder<BarcodeScanCubit, BarcodeScanState>(
          bloc: cubit,
          builder: (context, state) {
            final sku = cubit.currentVariantSku;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!searchOnly)
                  AppChipSelect<BarcodeScanMode>(
                    multiple: false,
                    enabled: !state.busy,
                    selected: {state.mode},
                    options: [
                      AppChipOption(
                        value: BarcodeScanMode.search,
                        label: BarcodeScanKeys.searchMode.tr(context: context),
                      ),
                      AppChipOption(
                        value: BarcodeScanMode.add,
                        label: BarcodeScanKeys.addMode.tr(context: context),
                        enabled: !readOnly,
                      ),
                    ],
                    onChanged: (values) {
                      if (values.isNotEmpty) cubit.setMode(values.first);
                    },
                  ),
                if (!searchOnly &&
                    state.mode == BarcodeScanMode.add &&
                    sku != null) ...[
                  SizedBox(height: context.ui.spacing.xs),
                  AppText.raw(
                    BarcodeScanKeys.currentVariant.tr(
                      context: context,
                      namedArgs: {'sku': sku},
                    ),
                    type: SalesUnitsTextStyles.description,
                  ),
                ],
                SizedBox(height: context.ui.spacing.sm),
                AppScanInput(
                  screenId: 'product_barcodes',
                  scanService: scanService,
                  enabled: true,
                  onScan: cubit.submit,
                ),
                if (!searchOnly &&
                    state.mode == BarcodeScanMode.add &&
                    state.currentVariantId != null) ...[
                  SizedBox(height: context.ui.spacing.xs),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: AppButton(
                      BarcodeScanKeys.skip,
                      variant: AppButtonVariant.secondary,
                      onPressed: state.busy ? null : cubit.skip,
                    ),
                  ),
                ],
                if (state.outcome != null) ...[
                  SizedBox(height: context.ui.spacing.sm),
                  _outcome(context, state.outcome!),
                ],
              ],
            );
          },
        ),
      );

  Widget _outcome(BuildContext context, BarcodeScanOutcome outcome) {
    if (outcome is BarcodeFoundHere) {
      return InlineBanner(
        messageKey: BarcodeScanKeys.foundHere,
        messageArgs: {'sku': outcome.sku},
      );
    }
    if (outcome is BarcodeFoundElsewhere) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InlineBanner(
            messageKey: BarcodeScanKeys.foundElsewhere,
            messageArgs: {'sku': outcome.owner.sku},
            variant: InlineBannerVariant.warning,
          ),
          if (outcome.owner.productId != productId) ...[
            SizedBox(height: context.ui.spacing.xs),
            AppButton(
              BarcodeScanKeys.openProduct,
              variant: AppButtonVariant.secondary,
              onPressed: () => context.go(
                ProductsRoutes.productDetailsPath(outcome.owner.productId),
              ),
            ),
          ],
        ],
      );
    }
    if (outcome is BarcodeNotFound) {
      return const InlineBanner(
        messageKey: BarcodeScanKeys.notFound,
        variant: InlineBannerVariant.warning,
      );
    }
    if (outcome is BarcodeScanFailed) {
      return InlineBanner(
        messageKey: outcome.messageKey,
        variant: InlineBannerVariant.error,
      );
    }
    if (outcome is BarcodeAssigned) {
      return const InlineBanner(
        messageKey: BarcodeScanKeys.assigned,
        variant: InlineBannerVariant.success,
      );
    }
    if (outcome is BarcodeDuplicate) {
      return const InlineBanner(
        messageKey: BarcodeScanKeys.duplicate,
        variant: InlineBannerVariant.warning,
      );
    }
    if (outcome is BarcodeInvalidCheckDigit) {
      return const InlineBanner(
        messageKey: BarcodeScanKeys.invalidCheckDigit,
        variant: InlineBannerVariant.error,
      );
    }
    if (outcome is BarcodeScanReadOnly) {
      return const InlineBanner(
        messageKey: BarcodeScanKeys.readOnly,
        variant: InlineBannerVariant.error,
      );
    }
    if (outcome is BarcodeScanSessionDone) {
      return const InlineBanner(
        messageKey: BarcodeScanKeys.sessionDone,
        variant: InlineBannerVariant.success,
      );
    }
    return const SizedBox.shrink();
  }
}
