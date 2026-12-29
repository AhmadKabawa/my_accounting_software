import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_scan_input/app_scan_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'localization/pos_counter_keys.dart';
import 'pos_controller.dart';
import 'pos_widgets.dart';

/// Separate scanner focus and lookup only. No path from this surface to add().
class PosPriceCheck extends StatefulWidget {
  const PosPriceCheck({
    super.key,
    required this.controller,
    required this.scanner,
  });
  final PosController controller;
  final ScanService scanner;
  @override
  State<PosPriceCheck> createState() => _PosPriceCheckState();
}

class _PosPriceCheckState extends State<PosPriceCheck> {
  final focus = FocusNode();
  PosVariant? item;
  PosKeys? error;
  int revision = 0;
  bool loading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) focus.requestFocus();
    });
  }

  @override
  void dispose() {
    focus.dispose();
    super.dispose();
  }

  Future<bool> _lookup(String value) async {
    final c = widget.controller;
    final basket = c.basket;
    if (!c.editable || basket == null) return false;
    final current = ++revision;
    setState(() {
      loading = true;
      item = null;
      error = null;
    });
    try {
      for (final code in posBarcodeCandidates(value)) {
        final matches = await c.repo.catalog(
          c.session!,
          basket.listId,
          code,
          barcode: true,
          available: false,
          invoiceCurrency: basket.currency,
        );
        if (!mounted || current != revision || !c.inScope || c.basket != basket)
          return false;
        if (matches.length == 1) {
          setState(() => item = matches.single);
          return true;
        }
      }
      setState(() => error = PosKeys.notFound);
    } catch (_) {
      if (mounted && current == revision) setState(() => error = PosKeys.error);
    } finally {
      if (mounted && current == revision) setState(() => loading = false);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    insetPadding: context.ui.padding.all(AppSpacing.sm),
    title: const AppText(PosCounterKeys.checkPrice),
    content: SizedBox(
      width: AppComponentSize.detailsPanelWidth.of(context),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppScanInput(
              scanService: widget.scanner,
              focusNode: focus,
              labelKey: PosCounterKeys.checkHint,
              onScan: (event) => _lookup(event.value),
              onQuerySubmitted: _lookup,
            ),
            context.ui.spacing.gap(AppSpacing.sm),
            if (loading) const Center(child: AppLoadingIndicator()),
            if (error != null) AppText(error!),
            if (item case final product?) ...[
              if (product.title case final String name)
                AppText.raw(name, type: AppTextType.titleMedium),
              AppText.raw(product.details),
              if (product.price case final price?)
                posMoney(widget.controller, price, large: true)
              else
                const AppText(PosKeys.noPrice),
              AppText.raw(
                PosKeys.availableCount.tr(
                  context: context,
                  namedArgs: {'count': product.available.toString()},
                ),
              ),
            ],
          ],
        ),
      ),
    ),
    actions: [
      AppButton(PosKeys.backToSale, onPressed: () => Navigator.pop(context)),
    ],
  );
}
