import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';

import '../domain/admin_models.dart';
import '../domain/admin_repository.dart';
import 'admin_keys.dart';
import 'admin_widgets.dart';
import 'routing/admin_routes.dart';

class AdminRolePage extends StatefulWidget {
  const AdminRolePage({
    super.key,
    this.id,
    required this.repository,
    required this.access,
  });
  final int? id;
  final AdminRepository repository;
  final AccessCubit access;

  @override
  State<AdminRolePage> createState() => _AdminRolePageState();
}

class _AdminRolePageState extends State<AdminRolePage> {
  final _code = TextEditingController();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _search = TextEditingController();
  final _selected = <int>{};
  late Future<({AdminRole? role, List<AdminPermission> permissions})> _load =
      _read();
  bool _active = true, _dirty = false, _busy = false, _stale = false;
  AdminKeys? _notice;

  Future<({AdminRole? role, List<AdminPermission> permissions})> _read() async {
    final role = widget.id == null
        ? null
        : await widget.repository.role(widget.id!);
    final permissions = await widget.repository.permissions();
    if (mounted && role != null) {
      _code.text = role.code;
      _name.text = role.name;
      _description.text = role.description ?? '';
      _active = role.active;
      _selected.addAll(role.permissions);
    }
    return (role: role, permissions: permissions);
  }

  @override
  void dispose() {
    for (final controller in [_code, _name, _description, _search]) {
      controller.dispose();
    }
    super.dispose();
  }

  bool _canEdit(AdminRole? role) =>
      adminIsSuper(widget.access) &&
      !(role?.isSuper ?? false) &&
      !((widget.access.state.snapshot?.roles.any(
            (actorRole) => actorRole.code == role?.code,
          )) ??
          false);

  void _change([VoidCallback? mutate]) => setState(() {
    mutate?.call();
    _dirty = true;
    _notice = null;
  });

  Future<void> _save(AdminRole? role) async {
    if (!_canEdit(role) || _busy || _stale) return;
    if (_name.text.trim().isEmpty || _code.text.trim().isEmpty) {
      setState(() => _notice = AdminKeys.invalid);
      return;
    }
    final confirm = await showConfirmDialog(
      context,
      titleKey: AdminKeys.editRole,
      messageKey: AdminKeys.roleSaveConfirm,
      targetName: _code.text,
    );
    if (!mounted || !confirm || !_canEdit(role) || _busy || _stale) return;

    final actor = widget.access.state.snapshot?.userId;
    setState(() => _busy = true);
    try {
      await widget.repository.saveRole(
        original: role,
        code: _code.text.trim(),
        name: _name.text.trim(),
        description: _description.text.trim().isEmpty
            ? null
            : _description.text.trim(),
        active: _active,
        permissions: _selected.toSet(),
      );
      if (!mounted ||
          !widget.access.can(AdminRoutes.permission) ||
          actor != widget.access.state.snapshot?.userId) {
        return;
      }
      setState(() {
        _dirty = false;
        _busy = false;
      });
      MessageViewWidgets.showMessage(
        context,
        messageKey: AdminKeys.saved,
        type: MessageType.success,
      );
      if (context.canPop()) {
        context.pop(true);
      } else {
        context.goNamed(AdminRoutes.roles.name);
      }
    } on AdminIssue catch (issue) {
      if (mounted) {
        setState(() {
          _notice = AdminKeys.issue(issue);
          _stale =
              issue == AdminIssue.conflict || issue == AdminIssue.uncertain;
        });
      }
    } finally {
      if (mounted && _busy) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _load,
    builder: (context, state) {
      final data = state.data;
      final role = data?.role;
      final editable = _canEdit(role) && !_stale;
      final original = role?.permissions ?? const <int>{};
      final changedCount =
          _selected.difference(original).length +
          original.difference(_selected).length;
      final title = widget.id == null ? AdminKeys.addRole : AdminKeys.role;
      if (data == null) {
        return DetailPageTemplate(
          titleKey: title,
          breadcrumb: adminBreadcrumb(context, users: false, current: title),
          sections: const [],
          state: state.hasError ? AppPageState.error : AppPageState.loading,
          errorKey: AdminKeys.issue(state.error),
          onRetry: () => setState(() => _load = _read()),
        );
      }
      final modules = <String, List<AdminPermission>>{};
      final search = _search.text.trim().toLowerCase();
      for (final permission in data.permissions) {
        if (search.isNotEmpty &&
            ![
              permission.module,
              permission.code,
              permission.name,
            ].any((value) => value.toLowerCase().contains(search))) {
          continue;
        }
        (modules[permission.module] ??= []).add(permission);
      }

      return SettingsPageTemplate(
        titleKey: title,
        scope: adminBreadcrumb(context, users: false, current: title),
        dirty: editable && _dirty,
        saving: _busy,
        saveEnabled: editable && _dirty,
        onSave: editable ? () => _save(role) : null,
        sections: [
          AppPageSection(
            children: [
              if (_notice case final notice?) AppText(notice),
              if (role?.system ?? false) const AppText(AdminKeys.system),
              if (!editable && _notice == null)
                const AppText(AdminKeys.protectedRole),
              AppTextField(
                controller: _code,
                labelKey: AdminKeys.code,
                readOnly: role != null || !editable,
                enabled: !_busy,
                onChanged: (_) => _change(),
              ),
              AppTextField(
                controller: _name,
                labelKey: AdminKeys.name,
                readOnly: !editable,
                enabled: !_busy,
                onChanged: (_) => _change(),
              ),
              AppTextField(
                controller: _description,
                labelKey: AdminKeys.description,
                readOnly: !editable,
                enabled: !_busy,
                onChanged: (_) => _change(),
              ),
              AppSwitch(
                labelKey: AdminKeys.active,
                value: _active,
                onChanged: editable && !_busy
                    ? (active) => _change(() => _active = active)
                    : null,
              ),
            ],
          ),
          AppPageSection(
            titleKey: AdminKeys.permissions,
            children: [
              AppTextField(
                controller: _search,
                labelKey: AdminKeys.permissionSearch,
                onChanged: (_) => setState(() {}),
              ),
              if (editable && changedCount > 0)
                AppText.raw(
                  AdminKeys.changedPermissions.tr(
                    context: context,
                    namedArgs: {'count': changedCount.toString()},
                  ),
                ),
              if (modules.isEmpty) const AppText(AdminKeys.noResults),
              for (final group in modules.entries)
                FormSection(
                  children: [
                    AppText.raw(group.key),
                    for (final permission in group.value)
                      FormSection(
                        children: [
                          AppText.raw(permission.name),
                          AppText.raw(permission.code),
                          if (permission.description case final description?)
                            AppText.raw(description),
                          AppSwitch(
                            semanticsKey: AdminKeys.permissions,
                            value: _selected.contains(permission.id),
                            onChanged: editable && !_busy
                                ? (checked) => _change(() {
                                    if (checked) {
                                      _selected.add(permission.id);
                                    } else {
                                      _selected.remove(permission.id);
                                    }
                                  })
                                : null,
                          ),
                        ],
                      ),
                  ],
                ),
            ],
          ),
        ],
      );
    },
  );
}
