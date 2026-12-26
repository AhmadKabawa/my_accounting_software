import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../data/adjustment_repository.dart';
import '../data/adjustment_lookups.dart';
import '../domain/adjustment_access.dart';
import '../domain/balance_adjustment.dart';
import 'adjustment_keys.dart';
import 'adjustment_options_cubit.dart';
import 'adjustment_editor_form.dart';

Future<bool?> showAdjustmentEditor(
  BuildContext context, {
  required AccessCubit access,
  required AdjustmentRepository repository,
  required AdjustmentLookups lookups,
  int? partyId,
  int? currencyId,
  BalanceAdjustment? original,
}) {
  if (!access.can(AdjustmentAccess.manage) ||
      (original != null && !original.draft)) {
    return Future.value(false);
  }
  return showTransactionDialog<bool>(
    context,
    (_) => BlocBuilder<AccessCubit, AccessState>(
      bloc: access,
      builder: (_, state) {
        if (!access.can(AdjustmentAccess.manage)) {
          return EntityEditor(
            config: EntityEditorConfig(
              titleKey: AdjustmentKeys.title,
              canSave: false,
              isDirty: () => false,
              onSave: () async =>
                  const EntityEditorFailure(ErrorKeys.permission),
              builder: (_, _) => const AppText(ErrorKeys.permission),
            ),
          );
        }
        return BlocProvider(
          key: ValueKey(state.snapshot),
          create: (_) =>
              AdjustmentOptionsCubit(lookups, access, forEditor: true)..load(),
          child: BlocBuilder<AdjustmentOptionsCubit, AdjustmentOptionsState>(
            builder: (context, state) => switch (state) {
              AdjustmentOptionsReady() => AdjustmentEditorForm(
                access: access,
                repository: repository,
                lookups: lookups,
                options: state,
                original: original,
                partyId: partyId,
                currencyId: currencyId,
              ),
              _ => EntityEditor(
                config: EntityEditorConfig(
                  titleKey: AdjustmentKeys.add,
                  canSave: false,
                  isDirty: () => false,
                  onSave: () async => null,
                  state: state is AdjustmentOptionsLoading
                      ? AppPageState.loading
                      : AppPageState.error,
                  loadError: state is AdjustmentOptionsFailure
                      ? state.failure.messageKey
                      : null,
                  onRetry: context.read<AdjustmentOptionsCubit>().load,
                  builder: (_, _) => const SizedBox.shrink(),
                ),
              ),
            },
          ),
        );
      },
    ),
  );
}
