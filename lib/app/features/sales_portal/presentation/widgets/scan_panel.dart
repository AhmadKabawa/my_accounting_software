import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_scan_input/app_scan_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:flutter/material.dart';

import '../localization/portal_keys.dart';

/// Lookup returns the backend's own result type, or null for an unknown barcode.
class PortalScanPanel<T extends Object> extends StatefulWidget {
  const PortalScanPanel({
    super.key,
    required this.service,
    required this.lookup,
    required this.onFound,
    required this.errorLabel,
  });

  final ScanService service;
  final Future<T?> Function(String) lookup;
  final ValueChanged<T> onFound;
  final AppKey Function(Object) errorLabel;

  @override
  State<PortalScanPanel<T>> createState() => _ScanState<T>();
}

class _ScanState<T extends Object> extends State<PortalScanPanel<T>> {
  bool busy = false;
  AppKey? error;

  Future<void> _scan(ScanEvent event) async {
    if (busy || event.value.trim().isEmpty) return;
    setState(() {
      error = null;
      busy = true;
    });
    T? result;
    try {
      result = await widget.lookup(event.value.trim());
    } catch (failure) {
      if (mounted) error = widget.errorLabel(failure);
    }
    if (!mounted) return;
    setState(() {
      busy = false;
      if (result == null) error ??= PortalKeys.scanAgain;
    });
    if (result != null && (ModalRoute.of(context)?.isCurrent ?? true)) {
      widget.onFound(result);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: context.ui.spacing.sm,
    children: [
      AppScanInput(
        scanService: widget.service,
        enabled: !busy,
        continuousScan: false,
        labelKey: PortalKeys.scan,
        onScan: _scan,
      ),
      if (busy) const AppLoadingIndicator(),
      if (error != null) Semantics(liveRegion: true, child: AppText(error!)),
    ],
  );
}
