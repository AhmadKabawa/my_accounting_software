import 'package:accounting_software/app/core/routing/unsaved_changes_guard.dart';
import 'editor_guard.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../domain/account_tree.dart';
import '../domain/accounting_failure_keys.dart';
import '../domain/accounting_models.dart';
import 'accounting_cubit.dart';
import 'localization/accounting_keys.dart';

Future<Object?> showAccountEditor(
  BuildContext context,
  AccountingCubit cubit,
  AccountingSnapshot snapshot, {
  GlAccount? original,
  GlAccount? parent,
}) {
  final guard = AccountingEditorGuard(UnsavedChangesGuardScope.maybeOf(context));
  return showTransactionDialog<Object?>(
  context,
  (_) => BlocBuilder<AccessCubit, AccessState>(
    bloc: cubit.access,
    builder: (_, _) => AccountEditor(
      cubit: cubit, snapshot: snapshot, original: original, parent: parent, guard: guard,
    ),
  ),
);
}

class AccountEditor extends StatefulWidget {
  const AccountEditor({
    super.key,
    required this.cubit,
    required this.snapshot,
    required this.guard,
    this.original,
    this.parent,
  });
  final AccountingEditorGuard guard;
  final AccountingCubit cubit;
  final AccountingSnapshot snapshot;
  final GlAccount? original;
  final GlAccount? parent;

  @override
  State<AccountEditor> createState() => _AccountEditorState();
}

class _AccountEditorState extends State<AccountEditor> {
  late final _code = TextEditingController(text: widget.original?.code);
  late final _name = TextEditingController(text: widget.original?.name);
  late final _changes = Listenable.merge([_code, _name]);
  late int? _parentId = widget.original?.parentId ?? widget.parent?.id;
  late AccountType _type = widget.original?.type ?? widget.parent?.type ?? AccountType.asset;
  late NormalBalance _normal = widget.original?.normalBalance ?? _type.defaultBalance;
  late bool _postable = widget.original?.postable ?? true;
  late bool _active = widget.original?.active ?? true;
  late final AccountDraft _initial;

  AccountDraft get _draft => AccountDraft(
    parentId: _parentId,
    code: _code.text,
    name: _name.text,
    type: _type,
    normalBalance: _normal,
    postable: _postable,
    active: _active,
  );

  @override
  void initState() {
    super.initState();
    _initial = _draft;
    _changes.addListener(_syncGuard);
  }

  void _syncGuard() => widget.guard.sync(context, _draft != _initial);

  @override
  void dispose() {
    widget.guard.unregister();
    _changes.removeListener(_syncGuard);
    _code.dispose();
    _name.dispose();
    super.dispose();
  }

  void _changed(EntityEditorScope scope, VoidCallback update) {
    setState(update);
    _syncGuard();
    scope.clearFailure();
    scope.changed();
  }

  @override
  Widget build(BuildContext context) {
    final original = widget.original;
    final system = original?.system == true;
    final tree = AccountTree(widget.snapshot.accounts);
    final parents = tree.parentOptions(original?.id);
    final deactivation = original?.active == true
        ? tree.deactivateProblem(original!, widget.snapshot,
            completeMovementScope: widget.cubit.completeMovementScope)
        : null;
    final mappingsFailure = widget.snapshot.mappingsFailure;
    final hasChildren = original != null && tree.children(original.id).isNotEmpty;
    final mapped = original != null && widget.snapshot.mappings.any(
      (row) => row.accountId == original.id,
    );
    return EntityEditor(
      config: EntityEditorConfig(
        titleKey: original == null ? AccountingKeys.add : AccountingKeys.edit,
        changes: _changes,
        isEditing: original != null,
        requireDirtyToSave: original != null,
        isDirty: () => _draft != _initial,
        canSave: widget.cubit.canManage,
        onSave: () async {
          widget.guard.busy = true;
          _syncGuard();
          final result = await widget.cubit.save(_draft, original: original).whenComplete(() {
            widget.guard.busy = false;
            if (mounted) _syncGuard();
          });
          if (result.isRight()) widget.guard.unregister();
          return result.fold(
            (failure) => EntityEditorFailure(failure.messageKey,
              fieldErrors: failure.messageKey == AccountingFailureKeys.duplicate
                  ? {'code': failure.messageKey} : const {}),
            EntityEditorSuccess.new,
          );
        },
        builder: (context, scope) => FormSection(children: [
          if (system) const InlineBanner(messageKey: AccountingKeys.system),
          CoreEntityPickerField<int>.fromSource(
            label: AccountingKeys.parent.tr(context: context),
            source: EntityPickerSource<int>(
              canRead: widget.cubit.canRead,
              canQuickAdd: false,
              unknownItemLabel: AccountingKeys.unknownReference.tr(context: context),
              options: [
                for (final parent in parents)
                  AppEntityOption(value: parent.id, label: parent.name, subtitle: parent.code),
              ],
            ),
            selected: [if (_parentId != null) _parentId!],
            enabled: !scope.busy && !system && widget.cubit.canManage,
            onChanged: (ids) => _changed(scope, () {
              _parentId = ids.firstOrNull;
              final parent = widget.snapshot.account(_parentId);
              if (parent != null) {
                _type = parent.type;
                _normal = _type.defaultBalance;
              }
            }),
          ),
          FormFieldRow(children: [
            AppTextField(
              controller: _code, labelKey: AccountingKeys.code,
              fieldWidth: AppFieldWidth.small,
              isRequired: true, enabled: !scope.busy && !system && widget.cubit.canManage,
              validator: (value) {
                final error = scope.fieldErrorFor('code');
                if (error != null) return error.tr(context: context);
                if (value == null || value.trim().isEmpty || value.trim().length > 30) {
                  return AccountingFailureKeys.invalid.tr(context: context);
                }
                return null;
              },
              onChanged: (_) => scope.clearFailure(),
            ),
            AppTextField(
              controller: _name, labelKey: AccountingKeys.accountName,
              fieldWidth: AppFieldWidth.medium,
              validator: (value) => value == null || value.trim().isEmpty ||
                  value.trim().length > 200 ? AccountingFailureKeys.invalid.tr(context: context) : null,
              isRequired: true, enabled: !scope.busy && widget.cubit.canManage,
              onChanged: (_) => scope.clearFailure(),
            ),
          ]),
          if (_parentId != null && !system)
            const InlineBanner(messageKey: AccountingKeys.inherits),
          _choice<AccountType>(context, scope, AccountingKeys.type,
            AccountType.values, _type, !system && _parentId == null, (value) {
              _type = value;
              _normal = value.defaultBalance;
            }, (value) => AccountingKeys.values.byName(value.name)),
          _choice<NormalBalance>(context, scope, AccountingKeys.normal,
            NormalBalance.values, _normal, !system, (value) => _normal = value,
            (value) => AccountingKeys.values.byName(value.name)),
          AppSwitch(
            labelKey: AccountingKeys.postable, value: _postable,
            onChanged: scope.busy || hasChildren || mapped ||
                (original?.postable == true && mappingsFailure != null) ||
                !widget.cubit.canManage
                ? null : (value) => _changed(scope, () => _postable = value),
          ),
          if (hasChildren) const InlineBanner(messageKey: AccountingFailureKeys.children),
          if (mapped) const InlineBanner(messageKey: AccountingFailureKeys.mapped),
          AppSwitch(
            labelKey: AccountingKeys.active, value: _active,
            onChanged: scope.busy || deactivation != null ||
                (original?.active == true && mappingsFailure != null) ||
                !widget.cubit.canManage
                ? null : (value) => _changed(scope, () => _active = value),
          ),
          if (original != null && mappingsFailure != null &&
              (original.active || original.postable))
            InlineBanner(
              messageKey: mappingsFailure.messageKey,
              variant: InlineBannerVariant.error,
            ),
          if (deactivation != null)
            InlineBanner(messageKey: AccountingFailureKeys.values.byName(deactivation.name)),
        ]),
      ),
    );
  }

  Widget _choice<T>(
    BuildContext context, EntityEditorScope scope, AppKey key,
    List<T> values, T selected, bool enabled, ValueChanged<T> change,
    AppKey Function(T) label,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AppText(key, type: AppTextType.labelMedium),
      context.ui.spacing.gap(AppSpacing.xs),
      AppChipSelect<T>(
        options: [
          for (final value in values)
            AppChipOption(value: value, label: label(value).tr(context: context)),
        ],
        selected: {selected},
        multiple: false,
        enabled: enabled && !scope.busy && widget.cubit.canManage,
        onChanged: (ids) {
          if (ids.isNotEmpty) _changed(scope, () => change(ids.single));
        },
      ),
    ],
  );
}
