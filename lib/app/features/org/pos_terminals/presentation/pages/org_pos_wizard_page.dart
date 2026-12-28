import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stepper/app_stepper.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import 'package:accounting_software/app/core/presentation/widgets/wizard_scaffold/wizard_scaffold.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/routing/cashboxes_routes.dart';
import 'package:accounting_software/app/features/org/presentation/org_keys.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../domain/org_pos_repository.dart';
import '../localization/org_pos_keys.dart';
import '../org_pos_form_cubit.dart';
import '../widgets/org_pos_fields.dart';
import '../widgets/org_pos_picker.dart';

class OrgPosWizardPage extends StatelessWidget {
  const OrgPosWizardPage({
    super.key,
    required this.repository,
    required this.access,
    required this.branch,
  });

  final OrgPosRepository repository;
  final AccessCubit access;
  final int branch;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => OrgPosFormCubit(repository, access, branch),
    child: const _OrgPosWizard(),
  );
}

class _OrgPosWizard extends StatelessWidget {
  const _OrgPosWizard();

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<OrgPosFormCubit, OrgPosFormState>(
        builder: (context, state) {
          final cubit = context.read<OrgPosFormCubit>();
          final enabled = cubit.canManage && !state.saving;
          return WizardScaffold(
            titleKey: OrgPosKeys.add,
            steps: const [
              AppStep(label: OrgPosKeys.cashbox),
              AppStep(label: OrgPosKeys.terminal),
              AppStep(label: OrgPosKeys.cashiers),
            ],
            currentIndex: state.step,
            onStepChanged: cubit.stepTo,
            validateStep: (_) async => cubit.canManage && cubit.canAdvance,
            dirty: cubit.dirty,
            saving: state.saving,
            canAdvance: enabled && cubit.canAdvance,
            backLabelKey: OrgPosKeys.back,
            nextLabelKey: OrgKeys.next,
            finishLabelKey: CommonKeys.save,
            onFinish: () async {
              final result = await cubit.submit();
              if (context.mounted && result.isRight()) context.pop(true);
            },
            stepBuilder: (context, step) => Column(
              spacing: context.ui.spacing.md,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (state.failure case final failure?)
                  InlineBanner(
                    messageKey: failure.messageKey,
                    variant: InlineBannerVariant.error,
                  ),
                switch (step) {
                  0 => _WizardCashbox(cubit: cubit, enabled: enabled),
                  1 => OrgPosTerminalFields(cubit: cubit, enabled: enabled),
                  _ => FormFieldRow(
                    children: [
                      OrgPosPicker<String>(
                        label: OrgPosKeys.optionalCashier,
                        enabled: enabled,
                        selected: state.draft.initialUser,
                        load: (search, page) => cubit.repository.cashierOptions(
                          cubit.branch,
                          search,
                          page,
                        ),
                        onChanged: (value) => cubit.change(
                          cubit.state.draft.copyWith(
                            initialUser: value,
                            clearInitialUser: value == null,
                          ),
                        ),
                      ),
                    ],
                  ),
                },
              ],
            ),
          );
        },
      );
}

class _WizardCashbox extends StatefulWidget {
  const _WizardCashbox({required this.cubit, required this.enabled});

  final OrgPosFormCubit cubit;
  final bool enabled;

  @override
  State<_WizardCashbox> createState() => _WizardCashboxState();
}

class _WizardCashboxState extends State<_WizardCashbox> {
  int _revision = 0;

  @override
  Widget build(BuildContext context) => Column(
    spacing: context.ui.spacing.md,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      FormFieldRow(
        children: [
          OrgPosCashboxField(
            key: ValueKey(_revision),
            cubit: widget.cubit,
            enabled: widget.enabled,
          ),
        ],
      ),
      AppButton(
        OrgPosKeys.cashboxSetup,
        variant: AppButtonVariant.outlined,
        onPressed: !widget.enabled
            ? null
            : () async {
                await context.push(CashboxesRoutes.cashboxes.path);
                if (mounted) setState(() => _revision++);
              },
      ),
    ],
  );
}
