import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

/// Holds the secret only while one dialog is open. Copy requires an explicit
/// user action and uses the platform clipboard.
Future<void> showOneTimeSecret(
  BuildContext context, {
  required String value,
  required AppKey title,
  required AppKey instructions,
  required AppKey copy,
  required AppKey copied,
  required AppKey done,
  AppKey? warning,
  required bool Function() authorized,
  required Stream<void> authorizationChanges,
}) async {
  if (!authorized()) return;
  final visible = ValueNotifier<String?>(value);
  final subscription = authorizationChanges.listen((_) {
    if (!authorized()) visible.value = null;
  });
  try {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) visible.value = null;
        },
        child: ValueListenableBuilder(
          valueListenable: visible,
          builder: (context, secret, _) => AlertDialog(
            title: AppText(title),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                spacing: context.ui.spacing.md,
                children: [
                  if (warning != null) AppText(warning),
                  if (secret != null) ...[
                    AppText(instructions),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: AppText.raw(secret),
                    ),
                    _CopySecret(
                      value: () => authorized() ? visible.value : null,
                      copy: copy,
                      copied: copied,
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              AppButton(
                done,
                onPressed: () {
                  visible.value = null;
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  } finally {
    await subscription.cancel();
    visible.value = null;
    visible.dispose();
  }
}

class _CopySecret extends StatefulWidget {
  const _CopySecret({
    required this.value,
    required this.copy,
    required this.copied,
  });
  final String? Function() value;
  final AppKey copy, copied;
  @override
  State<_CopySecret> createState() => _CopySecretState();
}

class _CopySecretState extends State<_CopySecret> {
  bool copied = false;

  @override
  Widget build(BuildContext context) => AppButton(
    copied ? widget.copied : widget.copy,
    icon: AppIcons.copy,
    onPressed: () async {
      final secret = widget.value();
      if (secret == null) return;
      try {
        await Clipboard.setData(ClipboardData(text: secret));
        if (mounted && widget.value() != null) setState(() => copied = true);
      } on PlatformException {
        if (mounted) setState(() => copied = false);
      }
    },
  );
}
