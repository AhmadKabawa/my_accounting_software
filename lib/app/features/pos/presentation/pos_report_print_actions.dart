import 'package:flutter/widgets.dart';

import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';

import '../domain/pos_keys.dart';

/// Integration seam for repair 4B. The caller supplies the authorized,
/// immutable X/Z projection and checks current user/branch/permission in
/// [canPrint] (including server can_view_balances for X). Use a snapshot-specific
/// key so refreshed access and session data replace the old action.
class PosReportPrintActions extends StatefulWidget {
  const PosReportPrintActions({
    super.key,
    required this.canPrint,
    required this.compose,
    required this.send,
  });

  final bool Function() canPrint;
  final ComposedDocument Function(double widthMm) compose;
  final Future<PrintDocumentOutcome> Function(ComposedDocument) send;

  @override
  State<PosReportPrintActions> createState() => _PosReportPrintActionsState();
}

class _PosReportPrintActionsState extends State<PosReportPrintActions> {
  bool _busy = false;
  bool _failed = false;

  Future<void> _print(double width) async {
    if (_busy || !widget.canPrint()) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final document = widget.compose(width);
      if (!widget.canPrint()) return;
      final result = await widget.send(document);
      if (mounted && widget.canPrint()) {
        setState(() => _failed =
            result is! Sent && result is! DialogOpened && result is! Cancelled);
      }
    } catch (_) {
      if (mounted && widget.canPrint()) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.canPrint()) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: context.ui.spacing.sm,
      children: [
        if (_failed)
          const InlineBanner(
            messageKey: PosKeys.error,
            variant: InlineBannerVariant.error,
          ),
        Wrap(
          spacing: context.ui.spacing.sm,
          runSpacing: context.ui.spacing.sm,
          children: [
            AppButton(
              PosKeys.print58,
              onPressed: _busy ? null : () => _print(58),
              icon: AppIcons.printer,
              variant: AppButtonVariant.outlined,
            ),
            AppButton(
              PosKeys.printA4,
              onPressed: _busy ? null : () => _print(210),
              icon: AppIcons.printer,
              variant: AppButtonVariant.outlined,
            ),
            AppButton(
              PosKeys.print80,
              onPressed: _busy ? null : () => _print(80),
              icon: AppIcons.printer,
              variant: AppButtonVariant.outlined,
            ),
          ],
        ),
      ],
    );
  }
}
