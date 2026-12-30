import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../domain/accounting_models.dart';
import 'accounting_cubit.dart';
import 'mapping_editor.dart';
import 'localization/accounting_keys.dart';
import 'routing/accounting_routes.dart';

class MappingSection extends StatelessWidget {
  const MappingSection({super.key, required this.snapshot, required this.cubit, required this.query});
  final AccountingSnapshot snapshot;
  final AccountingCubit cubit;
  final Map<String, String> query;

  @override
  Widget build(BuildContext context) {
    if (snapshot.mappingsFailure case final failure?) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InlineBanner(messageKey: failure.messageKey, variant: InlineBannerVariant.error),
          AppButton(AccountingKeys.retryMappings, onPressed: cubit.retryMappings),
        ],
      );
    }
    final missing = snapshot.missingKeys;
    final onlyMissing = query['missing'] == '1';
    final rows = onlyMissing ? missing : snapshot.mappingKeys;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (snapshot.accountsFailure case final failure?) ...[
          InlineBanner(messageKey: failure.messageKey, variant: InlineBannerVariant.error),
          AppButton(AccountingKeys.retryAccounts, onPressed: cubit.retryAccounts),
        ],
        if (missing.isNotEmpty)
          InlineBanner(messageKey: AccountingKeys.missingWarning,
            variant: InlineBannerVariant.warning,
            messageArgs: {'count': missing.length.toString()}),
        if (onlyMissing)
          AppButton(AccountingKeys.clear, variant: AppButtonVariant.outlined,
            onPressed: () => context.go(AccountingRoutes.mapping.path)),
        if (rows.isEmpty) const AppText(AccountingKeys.noResults),
        if (query['key'] != null && !snapshot.mappingKeys.contains(query['key']))
          const InlineBanner(messageKey: AccountingKeys.notFound),
        for (final key in rows) ...[
          context.ui.spacing.gap(AppSpacing.sm),
          _mappingRow(context, key, query['key'] == key),
        ],
      ],
    );
  }

  Widget _mappingRow(BuildContext context, String key, bool expanded) {
    final global = snapshot.globalMapping(key);
    final overrides = snapshot.mappings.where((row) => row.key == key && row.branchId != null).toList();
    final title = mappingTitle(key);
    final description = mappingDescription(key);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (title == null) AppText.raw(key, type: AppTextType.titleSmall)
              else AppText(title, type: AppTextType.titleSmall),
              if (description != null) AppText(description, type: AppTextType.bodySmall),
            ])),
            AppRowActions(primary: [
              AppRowAction(
                icon: expanded ? AppIcons.collapse : AppIcons.expand,
                labelKey: expanded ? AccountingKeys.collapseRow : AccountingKeys.expandRow,
                onPressed: () {
                  final params = {...query};
                  if (expanded) { params.remove('key'); } else { params['key'] = key; }
                  context.go(Uri(path: AccountingRoutes.mapping.path, queryParameters: params).toString());
                },
              ),
            ]),
          ]),
          Wrap(
            spacing: context.ui.spacing.sm, runSpacing: context.ui.spacing.xs,
            children: [
              AppBadge(label: global == null ? AccountingKeys.unmapped : AccountingKeys.mapped),
              const AppText(AccountingKeys.global),
              _accountLabel(global),
              const AppText(AccountingKeys.overrides),
              AppText.raw(overrides.length.toString()),
            ],
          ),
          if (expanded) ...[
            context.ui.spacing.gap(AppSpacing.sm),
            if (cubit.canManage)
              AppButton(AccountingKeys.setGlobal, onPressed: snapshot.postingAccounts.isEmpty
                ? null : () => showMappingEditor(context, cubit, snapshot, key, existing: global)),
            for (final override in overrides)
              _override(context, override),
            if (cubit.canManage) ...[
              if (snapshot.postingAccounts.isEmpty)
                const InlineBanner(messageKey: AccountingKeys.noPostingAccounts),
              if (!_hasAvailableBranches(overrides))
                const InlineBanner(messageKey: AccountingKeys.noBranches),
              AppButton(AccountingKeys.addOverride, variant: AppButtonVariant.outlined,
                onPressed: snapshot.postingAccounts.isEmpty || !_hasAvailableBranches(overrides)
                    ? null : () => showMappingEditor(context, cubit, snapshot, key, branchOverride: true)),
            ],
          ],
        ],
      ),
    );
  }

  bool _hasAvailableBranches(List<AccountMapping> overrides) =>
    cubit.access.state.snapshot?.viewableBranches.any((branch) =>
      branch.canOperate && !overrides.any((row) => row.branchId == branch.id)) == true;

  Widget _accountLabel(AccountMapping? mapping) {
    final account = snapshot.account(mapping?.accountId);
    if (mapping == null) return const AppText(AccountingKeys.unmapped);
    return account == null
        ? const AppText(AccountingKeys.unknownReference)
        : AppText.raw('${account.code} — ${account.name}');
  }

  Widget _override(BuildContext context, AccountMapping mapping) {
    final branch = cubit.access.state.snapshot?.viewableBranches
        .where((row) => row.id == mapping.branchId).firstOrNull;
    final canEdit = mapping.branchId != null && cubit.canOperateBranch(mapping.branchId!);
    return Row(children: [
      Expanded(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (branch == null) const AppText(AccountingKeys.unknownReference)
          else AppText.raw(branch.name, type: AppTextType.labelMedium),
          _accountLabel(mapping),
        ],
      )),
      if (cubit.canManage)
        AppRowActions(singleOrMenu: true, primary: [
          AppRowAction(icon: AppIcons.edit, labelKey: AccountingKeys.edit,
            disabledReasonKey: AccountingKeys.unknownReference,
            onPressed: canEdit && snapshot.postingAccounts.isNotEmpty
                ? () => showMappingEditor(context, cubit, snapshot, mapping.key, existing: mapping, branchOverride: true)
                : null),
          AppRowAction(icon: AppIcons.delete, labelKey: AccountingKeys.deleteOverride,
            destructive: true, disabledReasonKey: AccountingKeys.unknownReference,
            onPressed: canEdit ? () => _delete(context, mapping) : null),
        ]),
    ]);
  }

  Future<void> _delete(BuildContext context, AccountMapping mapping) async {
    await showConfirmDialog(
      context, titleKey: AccountingKeys.deleteOverride,
      messageKey: AccountingKeys.confirmOverride,
      severity: ConfirmDialogSeverity.warning,
      onConfirm: () async => (await cubit.deleteOverride(mapping)).fold(
        (failure) => failure.messageKey, (_) => null),
    );
  }
}
