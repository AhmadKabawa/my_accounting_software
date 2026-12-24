import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/routing/route_item.dart';
import 'package:accounting_software/app/features/home/presentation/routing/home_routes.dart';
import 'package:accounting_software/app/features/parties/di/parties_di.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/presentation/party_detail_cubit.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';
import 'package:accounting_software/app/features/parties/presentation/pages/party_detail_page.dart';
import 'package:accounting_software/app/features/parties/presentation/pages/party_list_page.dart';
import 'package:accounting_software/app/features/parties/presentation/parties_overview_screen.dart';
import 'package:accounting_software/app/features/parties/presentation/widgets/party_role_editor.dart';
import 'package:accounting_software/app/features/parties/presentation/routing/parties_routes.dart';

List<RouteBase> buildPartiesGoRoutes({required AccessCubit accessCubit}) => [
  GoRoute(
    path: PartiesRoutes.overview.path,
    name: PartiesRoutes.overview.name,
    builder: (_, _) => const PartiesOverviewScreen(),
  ),
  ..._routes(accessCubit, PartyKind.supplier, PartiesRoutes.suppliers,
    PartiesRoutes.newSupplier, PartiesRoutes.supplierDetails),
  ..._routes(accessCubit, PartyKind.customer, PartiesRoutes.customers,
    PartiesRoutes.newCustomer, PartiesRoutes.customerDetails),
];

List<RouteBase> _routes(
  AccessCubit access, PartyKind kind, RouteItem list,
  RouteItem newRole, RouteItem details,
) => [
  GoRoute(
    path: list.path, name: list.name,
    pageBuilder: (_, state) => NoTransitionPage(
      key: state.pageKey,
      child: _PartyAccessPage(access: access, kind: kind),
    ),
  ),
  GoRoute(
    path: newRole.path, name: newRole.name,
    pageBuilder: (_, state) => NoTransitionPage(
      key: state.pageKey,
      child: _PartyAccessPage(access: access, kind: kind, create: true),
    ),
  ),
  GoRoute(
    path: details.path, name: details.name,
    pageBuilder: (_, state) {
      final id = int.tryParse(state.pathParameters['id'] ?? '');
      return NoTransitionPage(key: state.pageKey, child: _PartyAccessPage(
        access: access, kind: kind, id: id,
        invalid: id == null || id <= 0,
      ));
    },
  ),
];

class _PartyAccessPage extends StatelessWidget {
  const _PartyAccessPage({
    required this.access, required this.kind, this.id,
    this.create = false, this.invalid = false,
  });
  final AccessCubit access;
  final PartyKind kind;
  final int? id;
  final bool create;
  final bool invalid;

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: access,
    builder: (context, state) {
      final permissions = partiesAccess();
      if (invalid || !permissions.read(kind) ||
          create && !permissions.write(kind)) {
        final loading = !invalid &&
            (state.status == AccessStatus.initial ||
                state.status == AccessStatus.loading);
        return FormPageTemplate(
          titleKey: kind == PartyKind.supplier
              ? PartyKeys.suppliers : PartyKeys.customers,
          state: loading ? AppPageState.loading : AppPageState.content,
          child: Column(
            children: [
              AppText(invalid ? ErrorKeys.notFound : ErrorKeys.permission),
              if (!invalid)
                AppButton(CommonKeys.retry, onPressed: access.retry),
              AppButton(CommonKeys.goHome,
                onPressed: () => context.goNamed(HomeRoutes.home.name)),
            ],
          ),
        );
      }
      if (!create && id == null) {
        return BlocProvider.value(
          value: access,
          child: PartyListPage(key: ValueKey(kind), kind: kind),
        );
      }
      return BlocProvider(
        key: ValueKey((kind, id, create)),
        create: (_) => sl<PartyDetailCubit>(param1: kind, param2: id)..load(),
        child: create
            ? _PartyCreateDialog(kind: kind, access: access)
            : const PartyDetailPage(),
      );
    },
  );
}

/// Preserve old bookmarked /new routes without a second editor layout.
class _PartyCreateDialog extends StatefulWidget {
  const _PartyCreateDialog({required this.kind, required this.access});
  final PartyKind kind;
  final AccessCubit access;
  @override
  State<_PartyCreateDialog> createState() => _PartyCreateDialogState();
}

class _PartyCreateDialogState extends State<_PartyCreateDialog> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final cubit = context.read<PartyDetailCubit>();
      final saved = await showAppFormDialog<PartyRole>(
        context, (_) => PartyRoleEditor(cubit: cubit),
      );
      if (!mounted) return;
      if (context.canPop()) {
        context.pop(saved?.id);
      } else {
        context.goNamed(widget.kind == PartyKind.supplier
            ? PartiesRoutes.suppliers.name : PartiesRoutes.customers.name);
      }
    });
  }

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: widget.access,
    child: PartyListPage(key: ValueKey(widget.kind), kind: widget.kind),
  );
}
