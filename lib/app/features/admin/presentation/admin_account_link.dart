import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';

import '../domain/admin_models.dart';
import '../domain/admin_repository.dart';
import 'admin_keys.dart';
import 'routing/admin_routes.dart';

/// Integration surface for employee and owner details.
class AdminAccountLink extends StatelessWidget {
  const AdminAccountLink({
    super.key,
    required this.access,
    required this.partyId,
    required this.source,
  });
  final AccessCubit access;
  final int partyId;
  final AdminPartySource source;

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: access,
    builder: (context, state) => access.can(AdminRoutes.permission)
        ? _AccountLink(
            key: ValueKey((state.snapshot?.userId, partyId, source)),
            partyId: partyId,
            source: source,
          )
        : const SizedBox.shrink(),
  );
}

class _AccountLink extends StatefulWidget {
  const _AccountLink({super.key, required this.partyId, required this.source});
  final int partyId;
  final AdminPartySource source;

  @override
  State<_AccountLink> createState() => _AccountLinkState();
}

class _AccountLinkState extends State<_AccountLink> {
  late Future<AdminParty> _party = _load();

  Future<AdminParty> _load() =>
      sl<AdminRepository>().party(widget.source, widget.partyId);

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _party,
    builder: (context, snapshot) {
      if (snapshot.data?.accountId case final accountId?) {
        return Wrap(
          children: [
            const AppBadge(label: AdminKeys.linked, tone: AppBadgeTone.success),
            AppButton(
              AdminKeys.openUser,
              onPressed: () => context.pushNamed(
                AdminRoutes.user.name,
                pathParameters: {'id': accountId},
              ),
            ),
          ],
        );
      }
      if (snapshot.data == null) {
        return snapshot.hasError
            ? AppButton(
                AdminKeys.lookup,
                onPressed: () => setState(() => _party = _load()),
              )
            : const SizedBox.shrink();
      }
      return AppButton(
        AdminKeys.grant,
        icon: AppIcons.person,
        onPressed: () async {
          await context.push(
            AdminRoutes.grant(
              widget.partyId,
              owner: widget.source == AdminPartySource.owner,
            ),
          );
          if (mounted) setState(() => _party = _load());
        },
      );
    },
  );
}
