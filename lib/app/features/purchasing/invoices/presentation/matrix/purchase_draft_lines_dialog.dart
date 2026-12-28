import '../../domain/purchase_invoice_access.dart';
import '../widgets/purchase_barcode_input.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/app_matrix_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../../domain/purchase_draft_line_scope.dart';
import '../../domain/purchase_invoice.dart';
import '../../domain/purchase_invoice_reference_data.dart';
import '../../domain/purchase_invoice_reference_repository.dart';
import '../cubit/purchase_invoice_editor_cubit.dart';
import '../cubit/purchase_invoice_editor_state.dart';
import '../localization/purchasing_invoice_keys.dart';
import 'purchase_draft_quick_fill.dart';
import 'purchase_variant_matrix.dart';

part 'purchase_draft_matrix_body.dart';

class PurchaseDraftLinesDialog extends StatefulWidget {
  const PurchaseDraftLinesDialog({
    super.key,
    required this.invoice,
    required this.scope,
    required this.references,
    required this.editor,
    required this.access,
    required this.snapshot,
  });

  final PurchaseInvoice invoice;
  final PurchaseDraftLineScope scope;
  final PurchaseInvoiceReferenceRepository references;
  final PurchaseInvoiceEditorCubit editor;
  final AccessCubit access;
  final AccessSnapshot snapshot;

  @override
  State<PurchaseDraftLinesDialog> createState() =>
      _PurchaseDraftLinesDialogState();
}

class _PurchaseDraftLinesDialogState extends State<PurchaseDraftLinesDialog> {
  final _quantity = TextEditingController();
  final _cost = TextEditingController();
  PurchaseVariantMatrix? _matrix;
  Set<int> _editableVariantIds = const {};
  int _preservedLines = 0;
  AppKey? _error;
  bool _requested = false;
  bool _saving = false;
  bool _needsReload = false;
  bool _scanning = false;
  late final Object _session;

  @override
  void initState() {
    super.initState();
    _session = PurchaseInvoiceAccess.sessionScope(
      widget.snapshot,
      widget.access.state.selectedBranchId,
    );
  }

  bool get _canScan =>
      widget.invoice.isDraft &&
      !_saving &&
      !_needsReload &&
      _hasOriginalAccess(widget.access.state) &&
      _editableInvoice;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_requested) return;
    _requested = true;
    _load();
  }

  Future<void> _load() async {
    final unspecified = CommonKeys.noValue.tr(context: context);
    final variants = <int, PurchaseVariantOption>{};
    var pageNumber = 1;
    while (true) {
      final result = await widget.references.variants(
        search: '',
        page: pageNumber,
        productId: widget.scope.productId,
      );
      if (!mounted) return;
      final page = result.fold((_) => null, (page) => page);
      if (page == null) {
        setState(() => _error = PurchasingInvoiceKeys.matrixUnavailable);
        return;
      }
      for (final option in page.items) {
        if (option.productId == widget.scope.productId) {
          variants[option.id] = option;
        }
      }
      if (pageNumber >= page.totalPages) break;
      if (page.currentPage != pageNumber || page.items.isEmpty) {
        setState(() => _error = PurchasingInvoiceKeys.matrixUnavailable);
        return;
      }
      pageNumber++;
    }

    try {
      final invoice = widget.invoice;
      final editable = variants.keys.toSet();
      final matrix = PurchaseVariantMatrix(
        variants: variants.values.toList(growable: false),
        warehouseId: widget.scope.warehouseId,
        currencyId: invoice.currencyId,
        currencyDecimalPlaces: invoice.currency!.rounding.decimalPlaces,
        noColorLabel: unspecified,
        noSizeLabel: unspecified,
        existingLines: widget.scope.existing(
          invoice,
          editableVariantIds: editable,
        ),
      );
      final controller = matrix.controller;
      _quantity.text = _uniform(
        controller,
        PurchaseVariantMatrix.quantityLayer,
      );
      _cost.text = _uniform(controller, PurchaseVariantMatrix.costLayer);
      setState(() {
        _editableVariantIds = editable;
        _preservedLines = invoice.items
            .where(
              (item) =>
                  widget.scope.contains(item) &&
                  !editable.contains(item.variantId),
            )
            .length;
        _matrix = matrix;
      });
    } on ArgumentError {
      setState(() => _error = PurchasingInvoiceKeys.matrixUnavailable);
    }
  }

  String _uniform(MatrixController controller, String layer) {
    final values = {
      for (final key in controller.activeKeys)
        controller.valueOf(layer, key).text,
    };
    return values.length == 1 ? values.single : '';
  }

  bool get _editableInvoice {
    final state = widget.editor.state;
    return !widget.editor.isClosed &&
        state is PurchaseInvoiceEditorReady &&
        state.invoice == widget.invoice &&
        !state.readOnly &&
        !state.requiresReview &&
        !state.isBusy;
  }

  Future<void> _save() async {
    if (_scanning || widget.access.state.status == AccessStatus.loading) return;
    final editor = widget.editor;
    final state = editor.state;
    if (editor.isClosed ||
        !_hasOriginalAccess(widget.access.state) ||
        state is! PurchaseInvoiceEditorReady ||
        state.invoice != widget.invoice ||
        state.readOnly ||
        state.requiresReview ||
        state.isBusy) {
      setState(() {
        _error = PurchasingInvoiceKeys.saveNeedsReload;
        _needsReload = true;
      });
      return;
    }
    try {
      final draft = widget.scope.replace(
        widget.invoice,
        _matrix!.exportLines(),
        editableVariantIds: _editableVariantIds,
      );
      editor.setDraft(draft);
      final accepted = editor.state;
      if (accepted is! PurchaseInvoiceEditorReady || accepted.draft != draft) {
        setState(() {
          _error = PurchasingInvoiceKeys.saveNeedsReload;
          _needsReload = true;
        });
        return;
      }
    } on ArgumentError {
      setState(() => _error = PurchasingInvoiceKeys.invalidDraftLines);
      return;
    } on CurrencyMismatchException {
      setState(() => _error = PurchasingInvoiceKeys.invalidDraftLines);
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    await editor.save();
    if (!mounted) return;
    final result = editor.state;
    if (result case PurchaseInvoiceEditorReady(
      invoice: final invoice?,
      draft: null,
      failure: null,
      requiresReview: false,
    ) when invoice.id == widget.invoice.id) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _saving = false;
      _needsReload =
          result is! PurchaseInvoiceEditorReady ||
          result.requiresReview ||
          result.readOnly;
      _error = _needsReload
          ? PurchasingInvoiceKeys.saveNeedsReload
          : (result as PurchaseInvoiceEditorReady).failure?.messageKey ??
                PurchasingInvoiceKeys.saveNeedsReload;
    });
  }

  void _scanningChanged(bool value) => setState(() => _scanning = value);
  void _validationChanged(AppKey? error) => setState(() => _error = error);

  @override
  void dispose() {
    _matrix?.dispose();
    _quantity.dispose();
    _cost.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: widget.access,
    builder: (context, state) =>
        state.status == AccessStatus.loading || _hasOriginalAccess(state)
        ? _dialog()
        : AppFormDialog(
            titleKey: PurchasingInvoiceKeys.editDraftLines,
            onSave: _save,
            saveEnabled: false,
            errorKey: PurchasingInvoiceKeys.detailPermissionDenied,
            child: const SizedBox.shrink(),
          ),
  );

  bool _hasOriginalAccess(AccessState state) =>
      state.isReady &&
      PurchaseInvoiceAccess.sessionScope(
            state.snapshot!,
            state.selectedBranchId,
          ) ==
          _session;

  Widget _dialog() {
    final matrix = _matrix;
    if (matrix == null) {
      return AppFormDialog(
        titleKey: PurchasingInvoiceKeys.editDraftLines,
        onSave: _save,
        saveEnabled: false,
        errorKey: _error,
        child: _error == null
            ? const Center(child: AppLoadingIndicator())
            : AppButton(
                CommonKeys.retry,
                onPressed: () {
                  setState(() => _error = null);
                  _load();
                },
              ),
      );
    }
    return ListenableBuilder(
      listenable: matrix.controller,
      builder: (context, _) => AppFormDialog(
        titleKey: PurchasingInvoiceKeys.editDraftLines,
        isEditing: true,
        saveLabelKey: PurchasingInvoiceKeys.saveDraft,
        busy: _saving,
        dirty: matrix.controller.canUndo,
        saveEnabled: _canScan && !_scanning,
        errorKey: _error,
        onSave: _save,
        child: _matrixBody(this, matrix),
      ),
    );
  }
}
