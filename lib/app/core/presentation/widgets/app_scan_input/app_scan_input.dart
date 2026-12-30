import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/scan_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';

import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';

import 'app_camera_scan_panel.dart';

class AppScanInput extends StatefulWidget {
  const AppScanInput({
    super.key,
    required this.onScan,
    required this.scanService,
    this.labelKey,
    this.enabled = true,
    this.focusNode,
    this.onQueryChanged,
    this.onQuerySubmitted,
    this.screenId,
    this.continuousScan = true,
    this.inlineControls = false,
  });

  final ValueChanged<ScanEvent> onScan;
  final ScanService scanService;
  final AppKey? labelKey;
  final bool enabled;
  final FocusNode? focusNode;

  /// Optional unified search mode; keyboard Enter submits a query while camera
  /// scans continue to use onScan. Legacy scanner-only mode is unchanged.
  final ValueChanged<String>? onQueryChanged;
  final Future<bool> Function(String)? onQuerySubmitted;

  /// Stable id under which this screen remembers its barcode settings.
  final String? screenId;

  /// False closes the camera after the first read (single-document lookup).
  final bool continuousScan;

  /// Use suffix actions and let Enter search without scanning in manual mode.
  final bool inlineControls;

  @override
  State<AppScanInput> createState() => _AppScanInputState();
}

class _AppScanInputState extends State<AppScanInput> {
  late final TextEditingController _controller;
  late FocusNode _focusNode;
  late bool _ownsFocusNode;
  int _queryRevision = 0;
  bool _barcodeOn = true;
  bool _cameraOpen = false;
  bool _touched = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _ownsFocusNode = widget.focusNode == null;
    _focusNode = widget.focusNode ?? FocusNode();
    _restore();
  }

  Future<void> _restore() async {
    final id = widget.screenId;
    if (id == null ||
        (!widget.inlineControls && widget.scanService is! LiveCameraScanService)) {
      return;
    }
    final saved = await ScanPreferences.read(id);
    if (!mounted || _touched) return;
    setState(() {
      _barcodeOn = saved.enabled;
      // A single-read screen never opens the camera by itself.
      _cameraOpen = saved.cameraOpen && widget.continuousScan &&
          _barcodeOn && widget.scanService is LiveCameraScanService;
    });
  }

  void _setModes({required bool barcodeOn, required bool cameraOpen}) {
    _touched = true;
    setState(() {
      _barcodeOn = barcodeOn;
      _cameraOpen = barcodeOn && cameraOpen;
    });
    // Keep the on-screen keyboard from covering the preview.
    if (_cameraOpen) _focusNode.unfocus();
    if (widget.screenId case final id?) {
      ScanPreferences.write(id, enabled: _barcodeOn, cameraOpen: _cameraOpen);
    }
  }

  void _emitCamera(String raw, {DateTime? at}) {
    final value = ScanInputNormalizer.normalize(raw);
    if (value.isEmpty || !widget.enabled ||
        (widget.inlineControls && (!_barcodeOn || !_cameraOpen))) return;
    widget.onScan(
      ScanEvent(
        raw: raw,
        value: value,
        source: ScanSourceKind.camera,
        at: at ?? DateTime.now(),
      ),
    );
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

  Future<void> _submitKeyboard() async {
    final raw = _controller.text;
    if (widget.inlineControls && !_barcodeOn) {
      if (widget.enabled) widget.onQueryChanged?.call(raw);
      return;
    }
    if (widget.onQuerySubmitted case final submit?) {
      if (!widget.enabled || raw.trim().isEmpty) return;
      final revision = ++_queryRevision;
      _controller.clear();
      final accepted = await submit(raw);
      if (!mounted || revision != _queryRevision || _controller.text.isNotEmpty)
        return;
      if (accepted) {
        widget.onQueryChanged?.call('');
      } else {
        _controller.text = raw;
      }
      _focusNode.requestFocus();
      return;
    }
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

  Widget _controls(LiveCameraScanService? live) {
    Widget action(String key, AppIconData icon, AppKey hint, bool selected,
        VoidCallback callback) {
      return Semantics(
        toggled: selected,
        child: AppIconButton(
          icon,
          key: ValueKey(key),
          tooltipKey: hint,
          size: AppButtonSize.small,
          variant: selected ? AppButtonVariant.secondary : AppButtonVariant.text,
          onPressed: widget.enabled ? callback : null,
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (live != null || widget.scanService.capabilities.camera)
          action('scan.camera', AppIcons.camera,
              _cameraOpen ? ScanKeys.closeCamera : ScanKeys.openCamera,
              _cameraOpen, () {
            _setModes(barcodeOn: true, cameraOpen: live != null && !_cameraOpen);
            if (live == null) _scanCamera();
          }),
        action('scan.barcode', AppIcons.scan,
            _barcodeOn ? ScanKeys.barcodeOn : ScanKeys.barcodeOff,
            _barcodeOn, () {
          _setModes(barcodeOn: !_barcodeOn, cameraOpen: false);
          if (_barcodeOn) _focusNode.requestFocus();
        }),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.scanService;
    final live = service is LiveCameraScanService ? service : null;
    final field = Row(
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
            onChanged: widget.onQueryChanged,
            suffix: widget.inlineControls ? _controls(live) : null,
          ),
        ),
        if (!widget.inlineControls && live == null && service.capabilities.camera) ...[
          SizedBox(width: context.ui.spacing.sm),
          AppButton(
            ScanKeys.scanWithCamera,
            icon: AppIcons.scan,
            onPressed: widget.enabled ? _scanCamera : null,
          ),
        ],
      ],
    );
    if (live == null) return field;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        field,
        if (!widget.inlineControls) ...[
          SizedBox(height: context.ui.spacing.xs),
          Wrap(
            spacing: context.ui.spacing.xs,
            runSpacing: context.ui.spacing.xs,
            children: [
              AppButton(
                _barcodeOn ? ScanKeys.barcodeOn : ScanKeys.barcodeOff,
                icon: AppIcons.scan,
                variant: _barcodeOn
                    ? AppButtonVariant.secondary
                    : AppButtonVariant.outlined,
                onPressed: () =>
                    _setModes(barcodeOn: !_barcodeOn, cameraOpen: _cameraOpen),
              ),
              if (_barcodeOn)
                AppButton(
                  _cameraOpen ? ScanKeys.closeCamera : ScanKeys.openCamera,
                  variant: AppButtonVariant.outlined,
                  onPressed: () =>
                      _setModes(barcodeOn: true, cameraOpen: !_cameraOpen),
                ),
            ],
          ),
        ],
        if (_cameraOpen && (!widget.inlineControls || widget.enabled)) ...[
          SizedBox(height: context.ui.spacing.xs),
          AppCameraScanPanel(
            service: live,
            enabled: widget.enabled,
            continuous: widget.continuousScan,
            onCode: _emitCamera,
            onDone: () => setState(() => _cameraOpen = false),
          ),
        ],
      ],
    );
  }
}
