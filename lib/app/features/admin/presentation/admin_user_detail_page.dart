import 'package:accounting_software/app/features/pricing/presentation/routing/pricing_routes.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/features/org/presentation/routing/org_routes.dart';

import '../domain/admin_models.dart';
import '../domain/admin_repository.dart';
import 'admin_keys.dart';
import 'admin_secret.dart';
import 'admin_user_editor.dart';
import 'admin_widgets.dart';
import 'routing/admin_routes.dart';

class AdminUserDetailPage extends StatefulWidget {
  const AdminUserDetailPage({
    super.key,
    required this.id,
    required this.repository,
    required this.access,
  });
  final String id;
  final AdminRepository repository;
  final AccessCubit access;

  @override
  State<AdminUserDetailPage> createState() => _AdminUserDetailPageState();
}

class _AdminUserDetailPageState extends State<AdminUserDetailPage> {
  late Future<AdminUser> _load = widget.repository.user(widget.id);
  bool _busy = false;
  AdminKeys? _notice;

  void _reload() => setState(() => _load = widget.repository.user(widget.id));

  Future<void> _action(AdminUser user, {required bool password}) async {
    final access = widget.access;
    final actor = access.state.snapshot?.userId;
    if (_busy || actor == null || !adminCanEdit(access, user)) return;
    final label = password
        ? AdminKeys.reset
        : (user.active ? AdminKeys.disable : AdminKeys.enable);
    final ok = await showConfirmDialog(
      context,
      titleKey: label,
      confirmLabelKey: label,
      targetName: user.username,
      messageKey: password ? AdminKeys.resetConfirm : AdminKeys.statusConfirm,
    );
    if (!ok ||
        !mounted ||
        _busy ||
        actor != access.state.snapshot?.userId ||
        !adminCanEdit(access, user)) {
      return;
    }
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      if (password) {
        await _reset(user, actor);
      } else {
        await widget.repository.saveUser(user, active: !user.active);
        if (mounted &&
            actor == access.state.snapshot?.userId &&
            access.can(AdminRoutes.permission)) {
          MessageViewWidgets.showMessage(
            context,
            messageKey: AdminKeys.saved,
            type: MessageType.success,
          );
        }
      }
    } on AdminIssue catch (issue) {
      if (mounted) setState(() => _notice = AdminKeys.issue(issue));
    } finally {
      if (mounted &&
          actor == access.state.snapshot?.userId &&
          access.can(AdminRoutes.permission)) {
        setState(() {
          _busy = false;
          _load = widget.repository.user(widget.id);
        });
      }
    }
  }

  Future<void> _reset(AdminUser original, String actor) async {
    final current = await widget.repository.user(original.id);
    if (!mounted ||
        actor != widget.access.state.snapshot?.userId ||
        !adminCanEdit(widget.access, current)) {
      return;
    }
    final password = generateAdminPassword();
    var flagFailed = false;
    try {
      await widget.repository.resetPassword(current.id, password);
    } on AdminIssue catch (issue) {
      if (issue != AdminIssue.flagFailed) rethrow;
      flagFailed = true;
    }
    if (!mounted ||
        !adminCanEdit(widget.access, current) ||
        actor != widget.access.state.snapshot?.userId) {
      return;
    }
    setState(
      () => _notice = flagFailed ? AdminKeys.flagFailed : AdminKeys.saved,
    );
    await revealAdminPassword(
      context,
      widget.access,
      actor,
      password,
      flagFailed: flagFailed,
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _load,
    builder: (context, state) {
      final user = state.connectionState == ConnectionState.done
          ? state.data
          : null;
      return DetailPageTemplate(
        titleKey: AdminKeys.user,
        breadcrumb: adminBreadcrumb(
          context,
          users: true,
          current: AdminKeys.user,
        ),
        state: user != null
            ? AppPageState.content
            : state.hasError
            ? AppPageState.error
            : AppPageState.loading,
        errorKey: AdminKeys.issue(state.error),
        onRetry: _reload,
        detailHeader: user == null
            ? null
            : AppDetailHeader(
                titleKey: AdminKeys.user,
                identity: adminText(user.username),
                status: adminStatus(user.active),
                actions: [
                  if (adminCanEdit(widget.access, user)) ...[
                    AppButton(
                      AdminKeys.editAccess,
                      onPressed: _busy
                          ? null
                          : () async {
                              final saved = await showAdminUserEditor(
                                context,
                                widget.repository,
                                widget.access,
                                user,
                              );
                              if (mounted &&
                                  context.mounted &&
                                  widget.access.can(AdminRoutes.permission)) {
                                if (saved) {
                                  MessageViewWidgets.showMessage(
                                    context,
                                    messageKey: AdminKeys.saved,
                                    type: MessageType.success,
                                  );
                                }
                                _reload();
                              }
                            },
                    ),
                    AppButton(
                      AdminKeys.reset,
                      onPressed: _busy
                          ? null
                          : () => _action(user, password: true),
                    ),
                    AppButton(
                      user.active ? AdminKeys.disable : AdminKeys.enable,
                      onPressed: _busy
                          ? null
                          : () => _action(user, password: false),
                    ),
                  ],
                  if (AssignmentButton.action(
                    context,
                    access: widget.access,
                    user: user.id,
                  ) case final assignment?)
                    assignment,
                  if (widget.access.canOperate(Permissions.pos.manage))
                    AppButton(
                      AdminKeys.pos,
                      onPressed: () => context.pushNamed(
                        OrgRoutes.posTerminals.name,
                        queryParameters: {'tab': 'cashiers'},
                      ),
                    ),
                ],
              ),
        summary: _notice == null ? null : AppText(_notice!),
        sections: user == null
            ? []
            : [
                AppPageSection(
                  children: [
                    AppDetailFields(
                      fields: [
                        AppDetailField(AdminKeys.name, adminText(user.name)),
                        AppDetailField(AdminKeys.email, adminText(user.email)),
                        AppDetailField(
                          AdminKeys.created,
                          adminText(adminDate(context, user.createdAt)),
                        ),
                        AppDetailField(
                          AdminKeys.lastLogin,
                          adminText(adminDate(context, user.lastLogin)),
                        ),
                        AppDetailField(
                          AdminKeys.mustChange,
                          AppText(
                            user.mustChangePassword
                                ? AdminKeys.yes
                                : AdminKeys.no,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                AppPageSection(
                  titleKey: AdminKeys.roles,
                  children: [
                    adminText(user.roles.map((role) => role.name).join(', ')),
                  ],
                ),
                AppPageSection(
                  titleKey: AdminKeys.branches,
                  children: [
                    if (user.branches.isEmpty) adminText(null),
                    for (final branch in user.branches)
                      FormSection(
                        children: [
                          adminText(branch.name ?? branch.id.toString()),
                          AppText(
                            branch.operate
                                ? AdminKeys.operate
                                : branch.view
                                ? AdminKeys.view
                                : AdminKeys.no,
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
