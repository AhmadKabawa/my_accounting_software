import 'dart:async';

import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_scan_input/app_scan_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

import '../../domain/purchase_invoice_reference_data.dart';
import '../../domain/purchase_invoice_reference_repository.dart';
import '../localization/purchasing_invoice_keys.dart';

class PurchaseBarcodeInput extends StatefulWidget {
  const PurchaseBarcodeInput({
    super.key,
    required this.access,
    required this.references,
    required this.canScan,
    required this.onVariant,
    required this.onPendingChanged,
  });

  final AccessCubit access;
  final PurchaseInvoiceReferenceRepository references;
  final bool Function() canScan;
  final FutureOr<AppKey?> Function(PurchaseVariantOption) onVariant;
  final ValueChanged<bool> onPendingChanged;

  @override
  State<PurchaseBarcodeInput> createState() => _PurchaseBarcodeInputState();
}

class _PurchaseBarcodeInputState extends State<PurchaseBarcodeInput> {
  Future<void> _tail = Future<void>.value();
  late final StreamSubscription<AccessState> _access;
  int _generation = 0;
  int _pending = 0;
  AppKey? _error;

  @override
  void initState() {
    super.initState();
    _access = widget.access.stream.listen((state) {
      if (!state.isReady || !widget.canScan()) _generation++;
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    unawaited(_access.cancel());
    super.dispose();
  }

  bool get _canScan =>
      mounted &&
      widget.canScan() &&
      (ModalRoute.of(context)?.isCurrent ?? true);

  void _enqueue(String barcode) {
    if (!_canScan) return;
    final generation = _generation;
    final first = _pending++ == 0;
    _tail = _tail.then((_) => _lookup(barcode, generation)).whenComplete(() {
      if (--_pending == 0 && mounted) widget.onPendingChanged(false);
    });
    if (first) {
      _error = null;
      widget.onPendingChanged(true);
    }
  }

  Future<void> _lookup(String barcode, int generation) async {
    bool isCurrent() => generation == _generation && _canScan;
    if (!isCurrent()) return;
    try {
      final result = await widget.references.variantForBarcode(barcode);
      if (!isCurrent()) return;
      final message = await result.fold<FutureOr<AppKey?>>(
        (failure) => failure is NotFoundFailure
            ? PurchasingInvoiceKeys.scanUnknown
            : failure.messageKey,
        widget.onVariant,
      );
      if (isCurrent()) setState(() => _error = message);
    } on Failure catch (failure) {
      if (isCurrent()) setState(() => _error = failure.messageKey);
    } on Exception {
      if (isCurrent()) {
        setState(() => _error = const UnexpectedFailure().messageKey);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: context.ui.spacing.sm,
    children: [
      AppScanInput(
        screenId: 'purchase_invoice',
        scanService: sl<ScanService>(),
        enabled: widget.canScan(),
        onScan: (event) => _enqueue(event.value),
      ),
      if (_pending > 0)
        Semantics(
          liveRegion: true,
          child: const AppText(PurchasingInvoiceKeys.scanPending),
        ),
      if (_error case final error?)
        InlineBanner(messageKey: error, variant: InlineBannerVariant.warning),
    ],
  );
}
