import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/org_pos_models.dart';
import '../localization/org_pos_keys.dart';
import '../org_pos_form_cubit.dart';
import '../org_pos_list_cubit.dart';
import '../widgets/org_pos_fields.dart';

Future<int?> editOrgPosTerminal(
  BuildContext context,
  OrgPosListCubit list,
  OrgPosTerminal terminal,
) => showAppFormDialog<int>(
  context,
  (_) => BlocProvider(
    create: (_) => OrgPosFormCubit(
      list.repository,
      list.access,
      list.branch,
      original: terminal,
    ),
    child: const _OrgPosEditor(),
  ),
);

class _OrgPosEditor extends StatelessWidget {
  const _OrgPosEditor();

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<OrgPosFormCubit, OrgPosFormState>(
        builder: (context, state) {
          final cubit = context.read<OrgPosFormCubit>();
          return EntityEditor(
            config: EntityEditorConfig(
              titleKey: OrgPosKeys.edit,
              isEditing: true,
              requireDirtyToSave: true,
              isDirty: () => cubit.dirty,
              saving: state.saving,
              canSave:
                  cubit.canManage &&
                  state.draft.validIdentity &&
                  (cubit.configurationLocked || state.draft.canSave),
              builder: (_, scope) => FormSection(
                children: [
                  OrgPosTerminalFields(
                    cubit: cubit,
                    enabled: !scope.busy && cubit.canManage,
                    includeCashbox: true,
                  ),
                ],
              ),
              onSave: () async {
                final result = await cubit.submit();
                return result.fold(
                  (failure) => EntityEditorFailure(failure.messageKey),
                  EntityEditorSuccess.new,
                );
              },
            ),
          );
        },
      );
}
