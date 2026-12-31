import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../domain/portal_settings_models.dart';
import '../cubit/portal_settings_cubit.dart';
import '../localization/portal_keys.dart';
import '../routing/sales_portal_routes.dart';

class PortalSettingsPage extends StatefulWidget {
  const PortalSettingsPage({super.key, required this.access});
  final AccessCubit access;

  @override
  State<PortalSettingsPage> createState() => _PolicyPageState();
}

class _PolicyPageState extends State<PortalSettingsPage> {
  final threshold = TextEditingController();
  final hours = TextEditingController();

  @override
  void dispose() {
    threshold.dispose();
    hours.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<PortalSettingsCubit, PolicyState>(
        builder: (context, state) {
          final c = context.read<PortalSettingsCubit>();
          final p = state.policy;
          final access = widget.access;
          final branch = access.state.snapshot!.viewableBranches
              .firstWhere((b) => b.id == c.branch);
          final editable = p?.canEdit == true &&
              access.canOperate(PortalRoutes.settings);
          final enabled = editable && !state.busy && !state.stale;
          final f = c.fields;
          Widget toggle(String key, PortalKeys label) => AppSwitch(
            labelKey: label,
            value: f[key] as bool,
            onChanged: enabled ? (v) => c.edit(key, v) : null,
          );
          Widget number(String key, PortalKeys label, TextEditingController t) {
            final value = f[key].toString();
            if (t.text != value) t.text = value;
            return AppTextField(
              controller: t,
              labelKey: label,
              keyboardType: TextInputType.number,
              enabled: enabled,
              onChanged: (v) => c.edit(key, v),
            );
          }
          Widget mode(String key) => Wrap(
            children: [
              for (final m in PortalStockDisplay.values)
                if (key == 'stock_display' || m != PortalStockDisplay.exact)
                  AppButton(
                    switch (m) {
                      PortalStockDisplay.exact => PortalKeys.exactStock,
                      PortalStockDisplay.level => PortalKeys.levelStock,
                      PortalStockDisplay.hidden => PortalKeys.hideStock,
                    },
                    variant: f[key] == m.name
                        ? AppButtonVariant.primary
                        : AppButtonVariant.outlined,
                    onPressed: enabled ? () => c.edit(key, m.name) : null,
                  ),
            ],
          );
          Future<void> save() async {
            final ok = await showConfirmDialog(
              context,
              titleKey: PortalKeys.policy,
              messageKey: PortalKeys.savePolicy,
              severity: ConfirmDialogSeverity.warning,
            );
            if (ok && mounted && access.state.selectedBranchId == c.branch &&
                access.canOperate(PortalRoutes.settings)) {
              await c.save();
            }
          }
          return SettingsPageTemplate(
            titleKey: PortalKeys.policy,
            scope: AppText.raw(branch.name),
            dirty: state.edits.isNotEmpty,
            saving: state.busy,
            saveEnabled: enabled && c.draft.valid &&
                c.draft.changesFrom(p!.values).isNotEmpty,
            onDiscard: c.discard,
            onSave: editable ? save : null,
            onCancel: state.busy ? null : () {
              if (state.edits.isNotEmpty) {
                c.discard();
              } else {
                context.go(PortalRoutes.catalog.path);
              }
            },
            sections: [
              if (state.busy || state.notice != null || !editable)
                AppPageSection(children: [
                  if (state.busy) const AppLoadingIndicator(),
                  if (state.notice case final notice?) AppText(notice),
                  if (state.stale && !state.busy)
                    AppButton(CommonKeys.retry, onPressed: c.read),
                  if (p != null && !editable) const AppText(PortalKeys.readPolicy),
                ]),
              if (p != null) ...[
                AppPageSection(titleKey: PortalKeys.visibility, children: [
                  mode('stock_display'),
                  number('low_stock_threshold', PortalKeys.threshold, threshold),
                  if (c.draft.lowStockThreshold < 0 || c.draft.lowStockThreshold > 1000)
                    const AppText(PortalKeys.invalidPolicy),
                  toggle('other_branches', PortalKeys.showBranches),
                  toggle('show_unavailable', PortalKeys.showOut),
                ]),
                AppPageSection(titleKey: PortalKeys.customerView, children: [
                  toggle('customer_mode_price', PortalKeys.showPrices),
                  mode('customer_mode_stock'),
                ]),
                AppPageSection(descriptionKey: PortalKeys.expiryHint, children: [
                  number('order_expiry_hours', PortalKeys.expiry, hours),
                  if (c.draft.orderExpiryHours < 1 || c.draft.orderExpiryHours > 168)
                    const AppText(PortalKeys.invalidPolicy),
                ]),
              ],
            ],
          );
        },
      );
}
