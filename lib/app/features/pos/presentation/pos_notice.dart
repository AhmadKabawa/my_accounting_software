import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../domain/pos_keys.dart';
import 'pos_controller.dart';

class PosSummaryRow extends StatelessWidget {
  const PosSummaryRow({
    super.key,
    required this.label,
    required this.value,
    this.labelType = AppTextType.bodyMedium,
    this.muted = false,
  });
  final AppKey label;
  final Widget value;
  final AppTextType labelType;
  final bool muted;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Flexible(
        child: AppText(
          label,
          type: labelType,
          color: muted ? Theme.of(context).colorScheme.onSurfaceVariant : null,
        ),
      ),
      SizedBox(width: context.ui.spacing.sm),
      value,
    ],
  );
}

class PosNotice extends StatelessWidget {
  const PosNotice({super.key, required this.controller});

  final PosController controller;

  @override
  Widget build(BuildContext context) => BlocBuilder<PosController, int>(
    bloc: controller,
    builder: (context, _) {
      final notice = controller.notice;
      if (controller.online && notice == null && !controller.busy) {
        return const SizedBox.shrink();
      }
      return Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!controller.online)
              const InlineBanner(
                messageKey: PosKeys.offline,
                variant: InlineBannerVariant.warning,
                selectable: false,
              ),
            if (!controller.online && notice != null)
              context.ui.spacing.gap(AppSpacing.xs),
            if (notice != null)
              InlineBanner(
                messageKey: notice,
                variant: InlineBannerVariant.error,
                selectable: false,
                onDismiss: () {
                  controller.notice = null;
                  controller.changed();
                },
              ),
            if (controller.busy) ...[
              context.ui.spacing.gap(AppSpacing.xs),
              const Align(
                alignment: AlignmentDirectional.centerStart,
                child: AppLoadingIndicator(),
              ),
            ],
          ],
        ),
      );
    },
  );
}
