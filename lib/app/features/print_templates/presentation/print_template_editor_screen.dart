import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/platform/file_picker/json_file_picker.dart';
import 'package:accounting_software/app/core/platform/image_picker/image_picker_port.dart';
import 'package:accounting_software/app/core/foundation/image/image_upload_cubit.dart';
import 'package:accounting_software/app/core/localization/keys/image_keys.dart';
import 'cubit/print_asset_upload.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import '../domain/print_asset_repository.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/keys/print_template_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/print_templates/presentation/cubit/print_templates_list_cubit.dart';

import 'editor/print_template_editor_history.dart';
import 'editor/print_template_editor_save_service.dart';
import 'editor/print_template_settings_panel.dart';
import 'print_template_editor_workspace.dart';
import 'editor/print_template_editor_toolbar.dart';
import 'localization/print_template_editor_keys.dart';
import 'editor/print_template_json_transfer.dart';
import 'localization/print_template_transfer_keys.dart';

part 'print_template_editor_page.part.dart';
part 'print_template_editor_assets.part.dart';

class PrintTemplateEditorScreen extends StatefulWidget {
  const PrintTemplateEditorScreen({
    super.key,
    required this.templateId,
    this.duplicate = false,
    required this.cubit,
  });
  final String templateId;
  final bool duplicate;
  final PrintTemplatesListCubit cubit;
  @override
  State<PrintTemplateEditorScreen> createState() =>
      _PrintTemplateEditorScreenState();
}

class _PrintTemplateEditorScreenState extends State<PrintTemplateEditorScreen> {
  PrintTemplateEditorHistory? _history;
  PrintTemplate? _initialTemplate;
  StoredPrintTemplate? _original;
  int? _selectedIndex;
  bool _loading = true;
  bool _saving = false;
  bool _readOnly = false;
  bool _exporting = false;
  bool _uploading = false;
  ImageUploadCubit? _assetUpload;
  List<String>? _bucketKeys;
  final _uploadedKeys = <String>{};
  AppKey? _error;
  PrintTemplate get _template => _history!.value;
  bool get _dirty => _history?.isDirty ?? false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    unawaited(_assetUpload?.close());
    super.dispose();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    final result = await widget.cubit.loadForEditor(
      templateId: widget.templateId,
    );
    if (!mounted) {
      return;
    }
    result.fold(
      (failure) => setState(() {
        _loading = false;
        _error = failure.messageKey;
      }),
      (stored) {
        final source =
            stored?.template ??
            PrintTemplate(
              id: 'draft',
              name: '',
              kind: PrintTemplateKind.label,
              printerRole: PrinterRole.label,
              widthMm: 50,
              heightMm: 30,
              schemaVersion: 1,
              elements: const [],
            );
        _original = stored;
        _readOnly = stored?.isBuiltIn == true && !widget.duplicate;
        final displayName =
            BuiltInPrintTemplates.nameKey(source)?.tr(context: context) ??
            source.name;
        final draft = widget.duplicate
            ? source.copyWith(
                id: 'draft',
                name: PrintTemplateKeys.duplicateName.tr(
                  context: context,
                  namedArgs: {'name': displayName},
                ),
              )
            : source.copyWith(name: displayName);
        setState(() {
          _initialTemplate = draft;
          _history = PrintTemplateEditorHistory(draft);
          _loading = false;
          _error = null;
        });
        _loadAssetKeys();
      },
    );
  }

  Future<void> _export({required bool file}) async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final json = PrintTemplateJsonTransfer.exportTemplate(_template);
      if (file) {
        final saved = await saveJsonFile(
          name: PrintTemplateJsonTransfer.fileName(_template.name),
          json: json,
        );
        if (!saved) return;
      } else {
        await Clipboard.setData(ClipboardData(text: json));
      }
      if (!mounted) return;
      MessageViewWidgets.showMessage(
        context,
        type: MessageType.success,
        messageKey: file
            ? PrintTemplateTransferKeys.fileSaved
            : PrintTemplateKeys.copied,
      );
    } catch (_) {
      if (!mounted) return;
      MessageViewWidgets.showMessage(
        context,
        type: MessageType.error,
        messageKey: PrintTemplateTransferKeys.fileActionFailed,
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _change(PrintTemplate next) {
    if (_saving || _readOnly || _history == null) return;
    setState(() {
      _history!.apply(next);
      _error = null;
    });
  }

  void _changeElement(PrintTemplateElement element) {
    final index = _selectedIndex;
    if (index == null || index >= _template.elements.length) return;
    final elements = [..._template.elements]..[index] = element;
    _change(_template.copyWith(elements: elements));
  }

  void _add(PrintTemplateElement element) {
    if (_history == null) {
      return;
    }
    final before = _template.elements.length;
    setState(() {
      _history!.insert(element);
      _error = null;
      _selectedIndex = _history!.value.elements.isEmpty
          ? null
          : _history!.value.elements.length - 1;
    });
    if (_history!.value.elements.length == before) {
      setState(() => _error = PrintTemplateEditorKeys.elementLimit);
    }
  }

  void _move(int from, int to) => setState(() {
    _history!.move(from, to);
    _selectedIndex = to;
    _error = null;
  });
  void _duplicate(int index) {
    final before = _template.elements.length;
    setState(() {
      _history!.duplicate(index);
      _selectedIndex = _history!.value.elements.length > index + 1
          ? index + 1
          : index;
      _error = _history!.value.elements.length == before
          ? PrintTemplateEditorKeys.elementLimit
          : null;
    });
  }

  void _remove(int index) => setState(() {
    _history!.remove(index);
    _selectedIndex = _history!.value.elements.isEmpty
        ? null
        : index.clamp(0, _history!.value.elements.length - 1).toInt();
    _error = null;
  });
  void _undo() => setState(() {
    if (_history == null) return;
    _history!.undo();
    _error = null;
    if (_selectedIndex != null &&
        _selectedIndex! >= _template.elements.length) {
      _selectedIndex = null;
    }
  });
  void _redo() => setState(() {
    _history?.redo();
    _error = null;
  });
  PrintTemplateDecodeError? _validationError() {
    if (_history == null) return PrintTemplateDecodeError.invalidShape;
    final decoded = PrintTemplateCodec.decode(
      PrintTemplateCodec.encode(
        _template.copyWith(name: _template.name.trim()),
      ),
    );
    return decoded is PrintTemplateDecodeFailure ? decoded.error : null;
  }

  Future<void> _save() async {
    if (_saving ||
        !context.read<AccessCubit>().can(Permissions.printTemplates.manage) ||
        !widget.cubit.canManage ||
        _readOnly ||
        _history == null) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final navigator = Navigator.of(context);
    final result = await PrintTemplateEditorSaveService.save(
      draft: _template,
      cubit: widget.cubit,
      original: _original,
      duplicate: widget.duplicate,
      assetResolver: sl.isRegistered<PrintStorageImageAssetResolver>()
          ? sl<PrintStorageImageAssetResolver>()
          : null,
    );
    if (!mounted) return;
    if (result.errorKey != null || result.saved == null) {
      setState(() {
        _saving = false;
        _error = result.errorKey ?? PrintTemplateEditorKeys.editorLoadFailed;
      });
      return;
    }
    _history!.markSaved(result.saved!.template);
    setState(() => _saving = false);
    await WidgetsBinding.instance.endOfFrame;
    if (mounted && navigator.mounted) {
      navigator.pop(true);
    }
  }

  void _editPage(VoidCallback change) => setState(change);

  @override
  Widget build(BuildContext context) => _buildPage(context);
}
