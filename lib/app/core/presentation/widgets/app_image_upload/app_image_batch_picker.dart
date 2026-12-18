import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/file_drop/file_drop_target.dart';
import 'package:accounting_software/app/core/platform/image_picker/file_picker_image_picker.dart';
import 'package:accounting_software/app/core/platform/image_picker/image_picker_port.dart';
import 'package:accounting_software/app/core/platform/platform_capabilities.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_dashed_border/app_dashed_border.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

/// Shared multi-image intake surface. Features own the queue and destination
/// assignment; this Core widget owns only file picking and desktop drop.
class AppImageBatchPicker extends StatefulWidget {
  const AppImageBatchPicker({
    super.key,
    required this.titleLabel,
    required this.hintLabel,
    required this.chooseLabel,
    required this.errorLabel,
    required this.onImagesSelected,
  });

  final AppKey titleLabel;
  final AppKey hintLabel;
  final AppKey chooseLabel;
  final AppKey errorLabel;
  final ValueChanged<List<PickedImage>> onImagesSelected;

  @override
  State<AppImageBatchPicker> createState() => _AppImageBatchPickerState();
}

class _AppImageBatchPickerState extends State<AppImageBatchPicker> {
  final MultiImagePickerPort _picker = const FilePickerImagePicker();
  bool _hovering = false;
  bool _failed = false;

  Future<void> _pickImages() async {
    try {
      final files = await _picker.pickImages();
      if (!mounted || files.isEmpty) return;
      setState(() => _failed = false);
      widget.onImagesSelected(files);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _onDropped(List<PickedImage> files) {
    if (files.isEmpty) return;
    setState(() => _failed = false);
    widget.onImagesSelected(files);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.ui.theme.colors;
    final dropZone = AppDashedBorder(
      color: _hovering ? colors.primary : colors.outline,
      fill: _hovering
          ? colors.primary.withValues(alpha: 0.08)
          : colors.surfaceContainerLow,
      borderRadius: AppRadius.md.circular(context),
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.lg.of(context)),
        child: Column(
          children: [
            AppText(widget.titleLabel, type: AppTextType.titleSmall),
            SizedBox(height: AppSpacing.xs.of(context)),
            AppText(widget.hintLabel, type: AppTextType.bodySmall),
            SizedBox(height: AppSpacing.md.of(context)),
            AppButton(
              widget.chooseLabel,
              onPressed: _pickImages,
              variant: AppButtonVariant.outlined,
            ),
            SizedBox(height: AppSpacing.xs.of(context)),
            AppText.raw(
              'JPEG · PNG · WebP · 5 MB',
              type: AppTextType.bodySmall,
            ),
          ],
        ),
      ),
    );

    Widget content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        dropZone,
        if (_failed) ...[
          SizedBox(height: AppSpacing.sm.of(context)),
          InlineBanner(
            messageKey: widget.errorLabel,
            variant: InlineBannerVariant.error,
          ),
        ],
      ],
    );

    if (PlatformCapabilities.supportsFileDrop) {
      content = FileDropTarget(
        onFilesDropped: (files) async => _onDropped(files),
        onHover: (hovering) {
          if (mounted && _hovering != hovering) {
            setState(() => _hovering = hovering);
          }
        },
        child: content,
      );
    }
    return content;
  }
}
