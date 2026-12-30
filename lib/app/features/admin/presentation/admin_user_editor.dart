import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';

import '../domain/admin_models.dart';
import '../domain/admin_repository.dart';
import 'admin_keys.dart';
import 'admin_widgets.dart';

Future<bool> showAdminUserEditor(
  BuildContext context,
  AdminRepository repository,
  AccessCubit access,
  AdminUser user,
) async {
  if (!adminCanEdit(access, user)) return false;
  return await showTransactionDialog<bool>(
        context,
        (_) => _AdminUserEditor(repository, access, user),
      ) ??
      false;
}

class _AdminUserEditor extends StatefulWidget {
  const _AdminUserEditor(this.repository, this.access, this.user);
  final AdminRepository repository;
  final AccessCubit access;
  final AdminUser user;
  @override
  State<_AdminUserEditor> createState() => _AdminUserEditorState();
}

class _AdminUserEditorState extends State<_AdminUserEditor> {
  late Set<int> _roles = {for (final role in widget.user.roles) role.id};
  late final _grants = {
    for (final grant in widget.user.branches) grant.id: grant,
  };
  late Future<List<List<AdminChoice>>> _choices = _load();
  bool _dirty = false;
  bool _stale = false;

  Future<List<List<AdminChoice>>> _load() => Future.wait<List<AdminChoice>>([
    widget.repository.roleChoices(),
    widget.repository.branchChoices(),
  ]);

  Future<EntityEditorOutcome> _save(List<AdminRole> choices) async {
    if (!adminCanEdit(widget.access, widget.user)) {
      return const EntityEditorFailure(AdminKeys.denied);
    }
    final roles = choices.where((role) => _roles.contains(role.id)).toList();
    final branches = _grants.values.where((branch) => branch.view).toList();
    if (_roles.isEmpty ||
        roles.length != _roles.length ||
        roles.any(
          (role) =>
              !role.active &&
              !widget.user.roles.any((original) => original.id == role.id),
        ) ||
        (!roles.any((role) => role.isSuper) && branches.isEmpty)) {
      return const EntityEditorFailure(AdminKeys.invalid);
    }
    try {
      await widget.repository.saveUser(
        widget.user,
        roles: _roles,
        branches: branches,
      );
      return const EntityEditorSuccess(true);
    } on AdminIssue catch (issue) {
      if (mounted &&
          (issue == AdminIssue.conflict || issue == AdminIssue.uncertain)) {
        setState(() => _stale = true);
      }
      return EntityEditorFailure(AdminKeys.issue(issue));
    }
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: widget.access,
    builder: (context, _) => FutureBuilder(
      future: _choices,
      builder: (context, state) {
        final data = state.data;
        final canEdit = adminCanEdit(widget.access, widget.user);
        final choices = [
          for (final role
              in data?.first.whereType<AdminRole>() ?? const <AdminRole>[])
            if (adminCanAssignRole(widget.access, role)) role,
        ];
        return EntityEditor(
          config: EntityEditorConfig(
            titleKey: AdminKeys.editAccess,
            isEditing: true,
            isDirty: () => _dirty,
            canSave: canEdit && data != null && _dirty && !_stale,
            onSave: () => _save(choices),
            builder: (context, scope) {
              if (!canEdit) return const AppText(AdminKeys.denied);
              if (data == null) {
                return FormSection(
                  children: [
                    AppText(
                      state.hasError ? AdminKeys.failed : AdminKeys.editAccess,
                    ),
                    if (state.hasError)
                      AppButton(
                        CommonKeys.retry,
                        onPressed: () => setState(() => _choices = _load()),
                      ),
                  ],
                );
              }
              return FormSection(
                children: [
                  AppText.raw(widget.user.username),
                  AdminRolePicker(
                    choices: choices,
                    selected: _roles,
                    enabled: !scope.busy && !_stale,
                    onChanged: (ids) => setState(() {
                      _roles = ids;
                      _dirty = true;
                    }),
                  ),
                  AdminBranchFields(
                    choices: data.last,
                    grants: _grants,
                    enabled: !scope.busy && !_stale,
                    onChanged: (grant) => setState(() {
                      _grants[grant.id] = grant;
                      _dirty = true;
                    }),
                  ),
                ],
              );
            },
          ),
        );
      },
    ),
  );
}
