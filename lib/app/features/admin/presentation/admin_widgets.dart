import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_formatter.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';

import '../domain/admin_models.dart';
import 'admin_keys.dart';
import 'routing/admin_routes.dart';

bool adminIsSuper(AccessCubit access) =>
    access.can(AdminRoutes.permission) &&
    (access.state.snapshot?.isSuperAdmin ?? false);

bool adminCanAssignRole(AccessCubit access, AdminRole role) {
  if (!access.can(AdminRoutes.permission)) return false;
  if (adminIsSuper(access)) return true;
  final codes = role.permissionCodes;
  return !role.isSuper &&
      codes != null &&
      codes.every((code) => access.can(Permission(code)));
}

bool adminCanEdit(AccessCubit access, AdminUser user) =>
    user.roleAssignmentsComplete &&
    access.can(AdminRoutes.permission) &&
    access.state.snapshot?.userId != user.id &&
    (!user.isSuper || adminIsSuper(access));

Widget adminText(String? value) => value == null || value.isEmpty
    ? const AppText(CommonKeys.noValue)
    : AppText.raw(value);

String? adminDate(BuildContext context, String? iso) {
  final date = DateTime.tryParse(iso ?? '');
  return date == null
      ? null
      : AppDateFormatter.format(
          date.toLocal(),
          localizations: MaterialLocalizations.of(context),
        );
}

Widget adminStatus(bool active) => AppBadge(
  label: active ? AdminKeys.active : AdminKeys.inactive,
  tone: active ? AppBadgeTone.success : AppBadgeTone.neutral,
);

Widget adminBreadcrumb(
  BuildContext context, {
  required bool users,
  required AdminKeys current,
}) => AppBreadcrumb(
  items: [
    AppBreadcrumbItem(
      label: users ? AdminKeys.users : AdminKeys.roles,
      onTap: () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.goNamed(
            users ? AdminRoutes.users.name : AdminRoutes.roles.name,
          );
        }
      },
    ),
    AppBreadcrumbItem(label: current),
  ],
);

class AdminRolePicker extends StatelessWidget {
  const AdminRolePicker({
    super.key,
    required this.choices,
    required this.selected,
    required this.onChanged,
    this.enabled = true,
  });
  final List<AdminRole> choices;
  final Set<int> selected;
  final ValueChanged<Set<int>> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) => CoreEntityPickerField<int>.fromSource(
    label: AdminKeys.roles.tr(context: context),
    selectionMode: AppEntitySelectionMode.multi,
    enabled: enabled,
    selected: selected.toList(),
    source: EntityPickerSource(
      options: [
        for (final role in choices)
          AppEntityOption(
            value: role.id,
            label: role.name,
            subtitle: role.code,
            isActive: role.active,
          ),
      ],
    ),
    onChanged: (values) => onChanged(values.toSet()),
  );
}

class AdminBranchFields extends StatelessWidget {
  const AdminBranchFields({
    super.key,
    required this.choices,
    required this.grants,
    required this.onChanged,
    this.enabled = true,
  });
  final List<AdminChoice> choices;
  final Map<int, AdminBranchGrant> grants;
  final ValueChanged<AdminBranchGrant> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) => FormSection(
    children: [
      for (final branch in choices)
        FormSection(
          children: [
            AppText.raw(branch.name),
            AppSwitch(
              labelKey: AdminKeys.view,
              value: grants[branch.id]?.view ?? false,
              onChanged: enabled && branch.active
                  ? (value) => onChanged(
                      AdminBranchGrant(
                        branch.id,
                        view: value,
                        operate: value && (grants[branch.id]?.operate ?? false),
                      ),
                    )
                  : null,
            ),
            AppSwitch(
              labelKey: AdminKeys.operate,
              value: grants[branch.id]?.operate ?? false,
              onChanged:
                  enabled && branch.active && (grants[branch.id]?.view ?? false)
                  ? (value) =>
                        onChanged(AdminBranchGrant(branch.id, operate: value))
                  : null,
            ),
          ],
        ),
    ],
  );
}
