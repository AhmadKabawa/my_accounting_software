import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/scan_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums/app_component_size.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

/// Inline camera preview under the search field, for continuous scanning.
class AppCameraScanPanel extends StatefulWidget {
  const AppCameraScanPanel({
    super.key,
    required this.service,
    required this.enabled,
    required this.continuous,
    required this.onCode,
    required this.onDone,
  });

  final LiveCameraScanService service;

  /// While false (screen busy) sightings are ignored, then retried.
  final bool enabled;
  final bool continuous;
  final ValueChanged<String> onCode;
  final VoidCallback onDone;

  @override
  State<AppCameraScanPanel> createState() => _AppCameraScanPanelState();
}

class _AppCameraScanPanelState extends State<AppCameraScanPanel> {
  final ScanGate _gate = ScanGate();
  String? _last;
  bool _done = false;

  void _onCode(String raw) {
    // A dialog above this screen (payment, discount) must not receive items.
    final covered = !(ModalRoute.of(context)?.isCurrent ?? true);
    if (!mounted || _done || !widget.enabled || covered) return;
    final code = ScanInputNormalizer.normalize(raw);
    if (code.isEmpty || !_gate.accept(code, DateTime.now())) return;
    setState(() => _last = code);
    widget.onCode(raw);
    if (!widget.continuous) {
      _done = true;
      widget.onDone();
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SizedBox(
        height: AppComponentSize.imageDropZoneMinHeight.of(context),
        child: widget.service.buildPreview(
          onCode: _onCode,
          error: const Center(child: AppText(ScanKeys.cameraError)),
        ),
      ),
      if (_last case final last?) ...[
        SizedBox(height: context.ui.spacing.xs),
        AppText.raw(
          ScanKeys.lastRead.tr(context: context, namedArgs: {'code': last}),
        ),
        if (widget.continuous)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppButton(
              ScanKeys.repeatLast,
              variant: AppButtonVariant.outlined,
              onPressed: widget.enabled ? () => widget.onCode(last) : null,
            ),
          ),
      ],
    ],
  );
}
