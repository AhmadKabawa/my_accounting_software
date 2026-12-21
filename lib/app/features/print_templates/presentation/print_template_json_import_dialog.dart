import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/keys/print_template_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/print_templates/presentation/cubit/print_templates_list_cubit.dart';
import 'package:accounting_software/app/features/print_templates/presentation/editor/print_template_json_transfer.dart';
import 'package:accounting_software/app/features/print_templates/presentation/localization/print_template_transfer_keys.dart';

final class PrintTemplateJsonImportDialog extends StatefulWidget {
  const PrintTemplateJsonImportDialog({super.key, required this.cubit});

  final PrintTemplatesListCubit cubit;

  @override
  State<PrintTemplateJsonImportDialog> createState() =>
      _PrintTemplateJsonImportDialogState();
}

final class _PrintTemplateJsonImportDialogState
    extends State<PrintTemplateJsonImportDialog> {
  final _controller = TextEditingController();
  PrintTemplateImportReady? _ready;
  Set<String> _missingAssets = {};
  String? _suggestedName;
  String? _chosenName;
  bool _nameConfirmed = false;
  bool _busy = false;
  AppKey? _errorKey;
  bool _saveFailed = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _review() async {
    if (!context.read<AccessCubit>().can(Permissions.printTemplates.manage) ||
        !widget.cubit.canManage) {
      setState(() => _errorKey = ErrorKeys.permission);
      return;
    }
    final result = PrintTemplateJsonTransfer.importJson(_controller.text);
    if (result is! PrintTemplateImportReady) {
      final rejected = result as PrintTemplateImportRejected;
      final errorKey = switch (rejected.error) {
        PrintTemplateTransferError.fileTooLarge =>
          PrintTemplateTransferKeys.fileTooLarge,
        PrintTemplateTransferError.unsupportedFormatVersion ||
        PrintTemplateTransferError.unsupportedCodecVersion =>
          PrintTemplateTransferKeys.unsupportedVersion,
        _ => PrintTemplateTransferKeys.invalidImport,
      };
      setState(() {
        _ready = null;
        _errorKey = errorKey;
      });
      return;
    }
    setState(() {
      _busy = true;
      _errorKey = null;
      _saveFailed = false;
    });
    final names = await widget.cubit.existingTemplateNames();
    if (!mounted) return;
    if (names == null) {
      setState(() {
        _busy = false;
        _errorKey = PrintTemplateKeys.remoteUnavailable;
      });
      return;
    }
    final suggested = PrintTemplateJsonTransfer.suggestedUniqueName(
      result.template.name,
      names,
    );
    setState(() {
      _ready = result;
      _missingAssets = PrintTemplateJsonTransfer.missingAssetKeys(
        result.template,
        widget.cubit.existingAssetKeys,
      );
      _suggestedName = suggested == result.template.name ? null : suggested;
      _chosenName = result.template.name;
      _nameConfirmed = suggested == result.template.name;
      _busy = false;
    });
  }

  void _useSuggestedName() {
    final suggested = _suggestedName;
    if (suggested == null) return;
    setState(() {
      _chosenName = suggested;
      _nameConfirmed = true;
    });
  }

  Future<void> _save() async {
    final ready = _ready;
    if (ready == null ||
        !_nameConfirmed ||
        _busy ||
        !context.read<AccessCubit>().can(Permissions.printTemplates.manage) ||
        !widget.cubit.canManage) {
      return;
    }
    setState(() {
      _busy = true;
      _saveFailed = false;
    });
    final result = await widget.cubit.saveTemplate(
      template: ready.template.copyWith(name: _chosenName),
    );
    if (!mounted) return;
    result.fold(
      (_) => setState(() {
        _busy = false;
        _saveFailed = true;
      }),
      (_) => Navigator.of(context).pop(true),
    );
  }

  @override
  Widget build(BuildContext context) => Dialog(
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: AppComponentSize.detailContentWidth.of(context),
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.all(context.ui.spacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AppText(PrintTemplateTransferKeys.importJson),
            context.ui.spacing.gap(AppSpacing.md),
            AppTextField(
              controller: _controller,
              labelKey: PrintTemplateTransferKeys.pasteJson,
              maxLines: 8,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
            ),
            context.ui.spacing.gap(AppSpacing.md),
            AppButton(
              PrintTemplateTransferKeys.reviewImport,
              onPressed: _busy ? null : _review,
              isLoading: _busy && _ready == null,
            ),
            if (_errorKey != null)
              AppCard(child: AppText(_errorKey!)),
            if (_ready case final ready?) ...[
              context.ui.spacing.gap(AppSpacing.md),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppText(PrintTemplateTransferKeys.importSummary),
                    AppText.raw(ready.template.name),
                    AppText.raw(
                      '${ready.template.widthMm} × ${ready.template.resolvedHeightMm ?? 0} mm',
                    ),
                    AppText.raw('${ready.template.elements.length} elements'),
                    if (_missingAssets.isNotEmpty) ...[
                      const AppText(PrintTemplateTransferKeys.missingAssets),
                      for (final key in _missingAssets) AppText.raw(key),
                    ],
                  ],
                ),
              ),
              if (_suggestedName != null) ...[
                context.ui.spacing.gap(AppSpacing.sm),
                const AppCard(
                  child: AppText(PrintTemplateTransferKeys.nameConflict),
                ),
                AppText.raw(_suggestedName!),
                AppButton(
                  PrintTemplateTransferKeys.useSuggestedName,
                  onPressed: _busy ? null : _useSuggestedName,
                  variant: AppButtonVariant.outlined,
                ),
              ],
              if (_saveFailed)
                const AppCard(
                  child: AppText(PrintTemplateTransferKeys.importSaveFailed),
                ),
              context.ui.spacing.gap(AppSpacing.md),
              AppButton(
                PrintTemplateTransferKeys.confirmImport,
                onPressed: _nameConfirmed && !_busy ? _save : null,
                isLoading: _busy,
              ),
            ],
            context.ui.spacing.gap(AppSpacing.sm),
            const AppText(PrintTemplateTransferKeys.fileImportUnavailable),
            AppButton(
              PrintTemplateTransferKeys.cancel,
              onPressed: _busy ? null : () => Navigator.of(context).pop(false),
              variant: AppButtonVariant.outlined,
            ),
          ],
        ),
      ),
    ),
  );
}
