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

typedef QuickCreateSave = Future<Failure?> Function(QuickCreateDraft draft);

class AppQuickCreateDialog extends StatefulWidget {
  const AppQuickCreateDialog({
    super.key,
    required this.initialName,
    required this.onSave,
  });

  final String initialName;
  final QuickCreateSave onSave;

  static Future<QuickCreateDraft?> show(
    BuildContext context, {
    required String initialName,
    required QuickCreateSave onSave,
  }) => showDialog<QuickCreateDraft>(
    context: context,
    builder: (_) =>
        AppQuickCreateDialog(initialName: initialName, onSave: onSave),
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
    final failure = await widget.onSave(draft);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _failure = failure;
    });
    if (failure == null) Navigator.of(context).pop(draft);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: AppText(QuickCreateDialogKeys.title, type: AppTextType.titleMedium),
    content: Form(
      key: _formKey,
      child: SizedBox(
        width: context.ui.screen.width(rate: 0.42),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(
              controller: _name,
              labelKey: QuickCreateDialogKeys.name,
              autofocus: true,
              inputFormatters: [LengthLimitingTextInputFormatter(150)],
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return QuickCreateDialogKeys.nameRequired.tr(
                    context: context,
                  );
                }
                if (value.trim().length > 150) {
                  return QuickCreateDialogKeys.nameTooLong.tr(context: context);
                }
                return null;
              },
            ),
            context.ui.spacing.gap(AppSpacing.md),
            AppTextField(
              controller: _code,
              labelKey: QuickCreateDialogKeys.code,
              inputFormatters: [LengthLimitingTextInputFormatter(150)],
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
  );
}
