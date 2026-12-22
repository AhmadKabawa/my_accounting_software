import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/platform/file_picker/json_file_picker.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'editor/print_template_preview.dart';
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
  const PrintTemplateJsonImportDialog({
    super.key,
    required this.cubit,
    this.filePicker = const PlatformJsonFilePicker(),
  });

  final JsonFilePicker filePicker;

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
  PrintTemplateDecodeFailure? _definitionError;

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
        _definitionError = rejected.definitionError;
      });
      return;
    }
    setState(() {
      _busy = true;
      _errorKey = null;
      _definitionError = null;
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

  void _edit([String? source]) {
    if (source != null) _controller.text = source;
    setState(() {
      _ready = null;
      _errorKey = null;
      _definitionError = null;
      _saveFailed = false;
    });
  }

  Future<void> _pickFile() async {
    setState(() => _busy = true);
    try {
      final source = await widget.filePicker.pick(
        maxBytes: PrintTemplateJsonTransfer.maxFileBytes,
      );
      if (mounted && source != null) _edit(source);
    } catch (error) {
      if (!mounted) return;
      _edit();
      setState(
        () => _errorKey = error is JsonFileTooLarge
            ? PrintTemplateTransferKeys.fileTooLarge
            : PrintTemplateTransferKeys.invalidImport,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AppFormDialog(
    titleKey: PrintTemplateTransferKeys.importJson,
    saveLabelKey: PrintTemplateTransferKeys.confirmImport,
    saveEnabled: _ready != null && _nameConfirmed,
    useFormActionBar: true,
    dirty: _controller.text.isNotEmpty,
    busy: _busy,
    errorKey: _saveFailed
        ? PrintTemplateTransferKeys.importSaveFailed
        : _errorKey,
    onSave: _save,
    child: Column(
      spacing: context.ui.spacing.md,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          controller: _controller,
          labelKey: PrintTemplateTransferKeys.pasteJson,
          maxLines: 8,
          readOnly: _busy,
          onChanged: (_) => _edit(),
          keyboardType: TextInputType.multiline,
          textInputAction: TextInputAction.newline,
        ),
        AppButtonGroup(
          buttons: [
            AppButton(
              PrintTemplateTransferKeys.chooseFile,
              onPressed: _busy ? null : _pickFile,
              variant: AppButtonVariant.outlined,
            ),
            AppButton(
              PrintTemplateTransferKeys.insertExample,
              onPressed: _busy
                  ? null
                  : () {
                      final template = BuiltInPrintTemplates.all.first;
                      _edit(
                        PrintTemplateJsonTransfer.exportTemplate(
                          template.copyWith(
                            name: BuiltInPrintTemplates.nameKey(
                              template,
                            )!.tr(context: context),
                          ),
                        ),
                      );
                    },
              variant: AppButtonVariant.outlined,
            ),
            AppButton(
              PrintTemplateTransferKeys.reviewImport,
              onPressed: _busy || _controller.text.trim().isEmpty
                  ? null
                  : _review,
              variant: AppButtonVariant.secondary,
            ),
          ],
        ),
        if (_definitionError case PrintTemplateDecodeFailure(
          :final path?,
          :final requiredField,
        ))
          AppText.raw(
            (requiredField
                    ? PrintTemplateTransferKeys.requiredPath
                    : PrintTemplateTransferKeys.invalidPath)
                .tr(context: context, namedArgs: {'path': path}),
          ),
        if (_ready case final ready?)
          AppCard(
            child: Column(
              spacing: context.ui.spacing.sm,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppText(PrintTemplateTransferKeys.importSummary),
                AppText.raw(_chosenName ?? ready.template.name),
                if (_missingAssets.isNotEmpty)
                  const AppText(PrintTemplateTransferKeys.missingAssets),
                if (_suggestedName != null && !_nameConfirmed) ...[
                  const AppText(PrintTemplateTransferKeys.nameConflict),
                  AppText.raw(_suggestedName!),
                  AppButton(
                    PrintTemplateTransferKeys.useSuggestedName,
                    onPressed: _busy ? null : _useSuggestedName,
                    variant: AppButtonVariant.outlined,
                  ),
                ],
                PrintTemplatePreview(
                  template: ready.template,
                  renderer: sl<PrintDocumentService>().renderer,
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
