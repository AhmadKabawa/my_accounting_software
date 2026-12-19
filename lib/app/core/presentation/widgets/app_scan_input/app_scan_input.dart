import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/scan_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';

class AppScanInput extends StatefulWidget {
  const AppScanInput({
    super.key,
    required this.onScan,
    required this.scanService,
    this.labelKey,
    this.enabled = true,
    this.focusNode,
  });

  final ValueChanged<ScanEvent> onScan;
  final ScanService scanService;
  final AppKey? labelKey;
  final bool enabled;
  final FocusNode? focusNode;

  @override
  State<AppScanInput> createState() => _AppScanInputState();
}

class _AppScanInputState extends State<AppScanInput> {
  late final TextEditingController _controller;
  late FocusNode _focusNode;
  late bool _ownsFocusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _ownsFocusNode = widget.focusNode == null;
    _focusNode = widget.focusNode ?? FocusNode();
  }

  @override
  void didUpdateWidget(covariant AppScanInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      if (_ownsFocusNode) _focusNode.dispose();
      _ownsFocusNode = widget.focusNode == null;
      _focusNode = widget.focusNode ?? FocusNode();
    }
    if (!oldWidget.enabled && widget.enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.enabled) _focusNode.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    if (_ownsFocusNode) _focusNode.dispose();
    super.dispose();
  }

  void _submitKeyboard() {
    final raw = _controller.text;
    final value = ScanInputNormalizer.normalize(raw);
    _controller.clear();
    if (value.isNotEmpty && widget.enabled) {
      widget.onScan(
        ScanEvent(
          raw: raw,
          value: value,
          source: ScanSourceKind.keyboardWedge,
          at: DateTime.now(),
        ),
      );
    }
    if (mounted && widget.enabled) _focusNode.requestFocus();
  }

  Future<void> _scanCamera() async {
    final result = await widget.scanService.scanWithCamera();
    if (!mounted || !widget.enabled) return;
    if (result case Scanned(:final event)) {
      final value = ScanInputNormalizer.normalize(event.value);
      if (value.isNotEmpty) {
        widget.onScan(
          ScanEvent(
            raw: event.raw,
            value: value,
            source: ScanSourceKind.camera,
            at: event.at,
          ),
        );
      }
    }
    if (mounted) _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: AppTextField(
          controller: _controller,
          labelKey: widget.labelKey ?? ScanKeys.scanInput,
          enabled: widget.enabled,
          focusNode: _focusNode,
          textInputAction: TextInputAction.done,
          onSubmitted: _submitKeyboard,
        ),
      ),
      if (widget.scanService.capabilities.camera) ...[
        SizedBox(width: context.ui.spacing.sm),
        AppButton(
          ScanKeys.scanWithCamera,
          icon: AppIcons.scan,
          onPressed: widget.enabled ? _scanCamera : null,
        ),
      ],
    ],
  );
}
