import 'dart:math' as math;

import 'package:dartz/dartz.dart' show Either;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_models.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/quick_create_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';

abstract final class QuickCreateDialogLimits {
  static const nameLength = 150;
}

typedef QuickCreateSave =
    Future<Either<Failure, QuickCreateResult>> Function(QuickCreateDraft draft);

class AppQuickCreateDialog extends StatefulWidget {
  const AppQuickCreateDialog({
    super.key,
    required this.initialName,
    required this.titleKey,
    required this.nameLabelKey,
    required this.codeLabelKey,
    required this.onSave,
  });

  final String initialName;
  final AppKey titleKey;
  final AppKey nameLabelKey;
  final AppKey codeLabelKey;
  final QuickCreateSave onSave;

  static Future<QuickCreateResult?> show(
    BuildContext context, {
    required String initialName,
    required AppKey titleKey,
    required AppKey nameLabelKey,
    required AppKey codeLabelKey,
    required QuickCreateSave onSave,
  }) => showDialog<QuickCreateResult>(
    context: context,
    barrierDismissible: false,
    builder: (_) => AppQuickCreateDialog(
      initialName: initialName,
      titleKey: titleKey,
      nameLabelKey: nameLabelKey,
      codeLabelKey: codeLabelKey,
      onSave: onSave,
    ),
  );

  @override
  State<AppQuickCreateDialog> createState() => _AppQuickCreateDialogState();
}

class _AppQuickCreateDialogState extends State<AppQuickCreateDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  final _code = TextEditingController();
  Failure? _failure;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _failure = null;
    });
    final draft = QuickCreateDraft(
      name: _name.text.trim(),
      code: _code.text.trim().isEmpty ? null : _code.text.trim(),
    );
    final result = await widget.onSave(draft);
    if (!mounted) return;
    result.fold(
      (failure) {
        setState(() {
          _saving = false;
          _failure = failure;
        });
      },
      (created) {
        setState(() => _saving = false);
        Navigator.of(context).pop(created);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final availableWidth =
        MediaQuery.sizeOf(context).width - context.ui.spacing.md * 2;
    final dialogWidth = math
        .min(AppComponentSize.formDialogWidth.of(context), availableWidth)
        .toDouble();
    return PopScope<QuickCreateResult>(
      canPop: !_saving,
      child: AlertDialog(
        insetPadding: context.ui.padding.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        title: AppText(widget.titleKey, type: AppTextType.titleMedium),
        content: Form(
          key: _formKey,
          child: SizedBox(
            width: dialogWidth,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppTextField(
                  controller: _name,
                  labelKey: widget.nameLabelKey,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  onSubmitted: _submit,
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(
                      QuickCreateDialogLimits.nameLength,
                    ),
                  ],
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return QuickCreateDialogKeys.nameRequired.tr(
                        context: context,
                      );
                    }
                    if (value.trim().length >
                        QuickCreateDialogLimits.nameLength) {
                      return QuickCreateDialogKeys.nameTooLong.tr(
                        context: context,
                      );
                    }
                    return null;
                  },
                ),
                context.ui.spacing.gap(AppSpacing.md),
                AppTextField(
                  controller: _code,
                  labelKey: widget.codeLabelKey,
                  textDirection: TextDirection.ltr,
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(
                      QuickCreateDialogLimits.nameLength,
                    ),
                  ],
                  onSubmitted: _submit,
                ),
                if (_failure != null) ...[
                  context.ui.spacing.gap(AppSpacing.sm),
                  AppText.raw(
                    _failure!.messageKey.tr(context: context),
                    type: AppTextType.bodySmall,
                    color: context.ui.theme.colors.error,
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          AppButton(
            QuickCreateDialogKeys.cancel,
            variant: AppButtonVariant.text,
            onPressed: _saving ? null : () => Navigator.of(context).pop(),
          ),
          AppButton(
            QuickCreateDialogKeys.save,
            isLoading: _saving,
            onPressed: _saving ? null : _submit,
          ),
        ],
      ),
    );
  }
}

// LEGACY: لا تستخدمه في كود جديد. المرجع: docs/ui/selection-components.md
