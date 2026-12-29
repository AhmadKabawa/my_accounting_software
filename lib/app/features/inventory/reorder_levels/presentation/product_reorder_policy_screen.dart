import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_controller.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_host.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_shell.dart';
import '../../adjustments/domain/stock_adjustment.dart';
import '../domain/product_reorder_repository.dart';
import '../domain/product_reorder_policy.dart';
import '../domain/reorder_level.dart';
import 'product_reorder_cubit.dart';
import 'product_reorder_fields.dart';
import 'product_reorder_keys.dart';
import 'reorder_keys.dart';

part 'product_reorder_panel_feedback.part.dart';
part 'product_reorder_panel_launcher.part.dart';

class _ProductReorderPanel extends StatefulWidget {
  const _ProductReorderPanel({
    required this.access,
    required this.canRead,
    required this.productName,
    this.onSaved,
  });

  final AccessCubit access;
  final bool Function() canRead;
  final String productName;
  final VoidCallback? onSaved;

  @override
  State<_ProductReorderPanel> createState() => _ProductReorderPanelState();
}

class _ProductReorderPanelState extends State<_ProductReorderPanel> {
  final _panel = WorkPanelController<Object?>();
  final _minimum = TextEditingController();
  final _reorder = TextEditingController();
  int? _variantId;
  int? _editingVariantId;
  bool _editing = false;
  bool _remove = false;
  bool _all = false;

  @override
  void dispose() {
    _panel.dispose();
    _minimum.dispose();
    _reorder.dispose();
    super.dispose();
  }

  PolicyLevels? get _levels {
    final min = LevelInput(_minimum.text).value;
    if (min == null || !LevelInput(_reorder.text).valid) return null;
    return (minimum: min, reorder: LevelInput(_reorder.text).value);
  }

  PolicyVariant? _variant(ProductReorderPolicy policy) =>
      policy.variants.where((row) => row.id == _variantId).firstOrNull;

  void _edit(
    ProductReorderPolicy policy,
    int? variantId, {
    bool remove = false,
  }) {
    final variant = _variant(policy);
    final levels = variantId == null ? policy.defaultLevels : variant?.levels;
    setState(() {
      _editing = true;
      _editingVariantId = variantId;
      _remove = remove;
      _all = false;
      _minimum.text = levels?.minimum.toString() ?? '';
      _reorder.text = levels?.reorder?.toString() ?? '';
    });
    _panel.setDirty(true);
  }

  void _endEdit() {
    setState(() {
      _editing = false;
      _editingVariantId = null;
      _remove = false;
      _all = false;
    });
    _panel.setDirty(false);
  }

  Map<String, String> _targetArgs(List<PolicyWarehouse> targets) => {
    'count': targets.length.toString(),
    'names': targets.map((row) => row.name).join(' · '),
  };

  Future<void> _save(
    ProductReorderCubit cubit,
    ProductReorderPolicy policy,
  ) async {
    if (cubit.state.pending != null) {
      await cubit.retry();
      return;
    }
    if (_all || _remove) {
      final confirmed = await showConfirmDialog(
        context,
        titleKey: ProductReorderKeys.action,
        messageKey: ProductReorderKeys.targetScope,
        messageArgs: _targetArgs(
          _all ? policy.allTargets : [policy.warehouse!],
        ),
        severity: ConfirmDialogSeverity.critical,
        impactKeys: [
          _remove
              ? ProductReorderKeys.confirmRemove
              : ProductReorderKeys.confirmDefault,
        ],
        confirmLabelKey: CommonKeys.save,
      );
      if (!mounted || !confirmed || !identical(cubit.state.policy, policy)) {
        return;
      }
    }
    await cubit.save(
      applyToAll: _all,
      levels: _remove ? null : _levels,
      variantId: _editingVariantId,
    );
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: widget.access,
    builder: (context, access) =>
        BlocConsumer<ProductReorderCubit, ProductReorderState>(
          listenWhen: (previous, state) => state.loading && !previous.loading,
          listener: (_, state) {
            if (_editing) _endEdit();
            if (state.receipt != null) widget.onSaved?.call();
          },
          builder: (context, state) =>
              _buildShell(context, state, widget.canRead()),
        ),
  );

  Widget _buildShell(
    BuildContext context,
    ProductReorderState state,
    bool canRead,
  ) {
    final cubit = context.read<ProductReorderCubit>();
    final policy = canRead ? state.policy : null;
    final editable = policy != null && cubit.canEdit(policy);
    final editingEnabled = editable && state.pending == null;
    final editor = _editing
        ? ProductReorderEditor(
            minimum: _minimum,
            reorder: _reorder,
            enabled: editingEnabled,
            remove: _remove,
            removeLabel: _editingVariantId == null
                ? ProductReorderKeys.removeDefault
                : ProductReorderKeys.inherit,
            invalid:
                !_remove &&
                _levels == null &&
                (_minimum.text.isNotEmpty || _reorder.text.isNotEmpty),
            onChanged: () => setState(() {}),
            onCancel: _endEdit,
            applyToAll: _all,
            onApplyToAll:
                editingEnabled &&
                    _editingVariantId == null &&
                    cubit.canApplyToAll(policy)
                ? (value) => setState(() => _all = value)
                : null,
          )
        : null;
    final selection = policy == null ? null : _variant(policy);
    final changed =
        _levels != null &&
        (_all ||
            (_editingVariantId == null
                ? _levels != policy?.defaultLevels ||
                      policy?.defaultUnitId != policy?.unitId
                : selection?.source != PolicySource.override ||
                      _levels != selection?.levels));
    final targets = policy?.warehouse == null
        ? const <PolicyWarehouse>[]
        : _all
        ? policy!.allTargets
        : [policy!.warehouse!];
    return ListenableBuilder(
      listenable: _panel,
      builder: (context, _) => PopScope(
        canPop: !_panel.dirty,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && !state.saving) _panel.requestClose();
        },
        child: WorkPanelShell(
          title: ProductReorderKeys.action,
          identity: _policyIdentity(widget.productName, policy?.warehouse),
          scope: _policySelector(
            context,
            policy,
            editing: _editing,
            onSelected: (id) {
              setState(() => _variantId = null);
              unawaited(cubit.selectWarehouse(id));
            },
          ),
          body: Column(
            spacing: context.ui.spacing.md,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!canRead)
                const InlineBanner(
                  messageKey: ErrorKeys.permission,
                  variant: InlineBannerVariant.error,
                )
              else ...[
                if (state.failure != null || state.receipt != null)
                  _policyNotice(state),
                if (state.loading)
                  const Center(child: AppLoadingIndicator())
                else if (policy == null)
                  AppButton(CommonKeys.retry, onPressed: cubit.open)
                else if (policy.warehouse != null)
                  ProductReorderFields(
                    policy: policy,
                    variant: selection,
                    onVariant: _editing
                        ? null
                        : (id) => setState(() => _variantId = id),
                    canEdit: editable,
                    onEdit: (id) => _edit(policy, id),
                    onRemove: (id) => _edit(policy, id, remove: true),
                    defaultEditor: _editingVariantId == null ? editor : null,
                    variantEditor: _editingVariantId == null ? null : editor,
                  )
                else if (policy.warehouses.isNotEmpty)
                  const AppText(ProductReorderKeys.chooseWarehouse),
              ],
            ],
          ),
          impact: editable && _editing
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppText.raw(
                      ProductReorderKeys.targetScope.tr(
                        context: context,
                        namedArgs: _targetArgs(targets),
                      ),
                    ),
                    const AppText(ProductReorderKeys.saveNow),
                  ],
                )
              : null,
          controller: _panel,
          saveMode: editable
              ? WorkPanelSaveMode.immediate
              : WorkPanelSaveMode.readOnly,
          showSizeControls: false,
          busy: state.saving,
          executionEnabled: state.pending != null
              ? cubit.canRetry
              : _editing &&
                    (_remove || changed) &&
                    (!_all || (policy != null && cubit.canApplyToAll(policy))),
          executeLabel: state.pending == null
              ? CommonKeys.save
              : CommonKeys.retry,
          onExecute: editable ? () => _save(cubit, policy) : null,
          onClose: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }
}
