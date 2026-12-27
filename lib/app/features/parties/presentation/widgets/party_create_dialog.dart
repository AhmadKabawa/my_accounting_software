import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/presentation/party_detail_cubit.dart';
import 'package:accounting_software/app/features/parties/presentation/pages/party_list_page.dart';
import 'package:accounting_software/app/features/parties/presentation/widgets/party_role_editor.dart';
import 'package:accounting_software/app/features/parties/presentation/routing/parties_routes.dart';

typedef PartyQuickCreateDraft = ({String name, String phone});

/// Preserve old bookmarked /new routes without a second editor layout.
class PartyCreateDialog extends StatefulWidget {
  const PartyCreateDialog({required this.kind, required this.access});
  final PartyKind kind;
  final AccessCubit access;

  /// Cashier uses the separately authorized quick-add RPC; do not give it
  /// the broader party-management permission required by PartyRoleEditor.
  static Future<PartyQuickCreateDraft?> quick(
    BuildContext context, {
    required bool Function() canQuickAdd,
    required AppKey title,
    required AppKey nameLabel,
    required AppKey phoneLabel,
    required AppKey cancel,
    required AppKey confirm,
  }) async {
    if (!canQuickAdd()) return null;
    final result = await showTransactionDialog<PartyQuickCreateDraft>(
      context,
      (_) => _PartyQuickFields(
        title: title,
        nameLabel: nameLabel,
        phoneLabel: phoneLabel,
        cancel: cancel,
        confirm: confirm,
      ),
    );
    return canQuickAdd() ? result : null;
  }

  @override
  State<PartyCreateDialog> createState() => PartyCreateDialogState();
}

class PartyCreateDialogState extends State<PartyCreateDialog> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final cubit = context.read<PartyDetailCubit>();
      final saved = await showAppFormDialog<PartyRole>(
        context,
        (_) => PartyRoleEditor(cubit: cubit),
      );
      if (!mounted) return;
      if (context.canPop()) {
        context.pop(saved?.id);
      } else {
        context.goNamed(
          widget.kind == PartyKind.supplier
              ? PartiesRoutes.suppliers.name
              : PartiesRoutes.customers.name,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: widget.access,
    child: PartyListPage(key: ValueKey(widget.kind), kind: widget.kind),
  );
}

class _PartyQuickFields extends StatefulWidget {
  const _PartyQuickFields({
    required this.title,
    required this.nameLabel,
    required this.phoneLabel,
    required this.cancel,
    required this.confirm,
  });
  final AppKey title, nameLabel, phoneLabel, cancel, confirm;

  @override
  State<_PartyQuickFields> createState() => _PartyQuickFieldsState();
}

class _PartyQuickFieldsState extends State<_PartyQuickFields> {
  final name = TextEditingController();
  final phone = TextEditingController();

  bool get valid => name.text.trim().isNotEmpty && phone.text.trim().isNotEmpty;

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText(widget.title, type: AppTextType.titleLarge),
        context.ui.spacing.gap(AppSpacing.sm),
        AppTextField(
          controller: name,
          labelKey: widget.nameLabel,
          isRequired: true,
          onChanged: (_) => setState(() {}),
        ),
        context.ui.spacing.gap(AppSpacing.sm),
        AppTextField(
          controller: phone,
          labelKey: widget.phoneLabel,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.done,
          isRequired: true,
          onChanged: (_) => setState(() {}),
          onSubmitted: _finish,
        ),
        context.ui.spacing.gap(AppSpacing.md),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: context.ui.spacing.sm,
          runSpacing: context.ui.spacing.xs,
          children: [
            AppButton(
              widget.cancel,
              onPressed: () => Navigator.of(context).pop(),
              variant: AppButtonVariant.outlined,
              size: AppButtonSize.large,
            ),
            AppButton(
              widget.confirm,
              onPressed: valid ? _finish : null,
              size: AppButtonSize.large,
            ),
          ],
        ),
      ],
    ),
  );

  void _finish() {
    if (valid) {
      Navigator.of(
        context,
      ).pop((name: name.text.trim(), phone: phone.text.trim()));
    }
  }
}
