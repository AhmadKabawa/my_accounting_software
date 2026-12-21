import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/org/domain/org_models.dart';
import 'package:accounting_software/app/features/org/presentation/branches_list_config.dart';
import 'package:accounting_software/app/features/org/presentation/org_access.dart';
import 'package:accounting_software/app/features/org/presentation/org_keys.dart';
import 'package:accounting_software/app/features/org/presentation/org_list_cubits.dart';
import 'package:accounting_software/app/features/org/presentation/routing/org_routes.dart';

class OrgScreen extends StatefulWidget {
  const OrgScreen({super.key});

  @override
  State<OrgScreen> createState() => _OrgScreenState();
}

class _OrgScreenState extends State<OrgScreen> {
  Branch? _created;

  Future<void> _setup(Branch branch) async {
    final access = context.read<AccessCubit>();
    final router = GoRouter.of(context);
    final location = GoRouterState.of(context).uri;
    setState(() => _created = null);
    if (!OrgAccess(access).branch(branch.id)) await access.retry();
    if (router.state.uri != location) return;
    await router.pushNamed(
      OrgRoutes.warehouses.name,
      pathParameters: {'id': branch.id.toString()},
      queryParameters: {'setup': 'damaged'},
    );
  }

  @override
  Widget build(BuildContext context) {
    final created = _created;
    return CrudListScreen(
      config: branchesListConfig(
        () => sl<BranchesCubit>(),
        (branch) => setState(() => _created = branch),
        created == null
            ? null
            : AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: context.ui.spacing.smMd,
                  children: [
                    AppText.raw(created.name, type: AppTextType.titleMedium),
                    const AppText(OrgKeys.createDamagedMessage),
                    AppButtonGroup(
                      buttons: [
                        AppButton(
                          OrgKeys.createDamagedTitle,
                          icon: AppIcons.warehouses,
                          onPressed: () => _setup(created),
                        ),
                        AppButton(
                          OrgKeys.later,
                          variant: AppButtonVariant.text,
                          onPressed: () => setState(() => _created = null),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
