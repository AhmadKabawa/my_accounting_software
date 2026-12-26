import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_access_page.dart';

import '../data/statement_repository.dart';
import '../data/statement_documents_repository.dart';
import '../domain/party_statement.dart';
import '../domain/statement_access.dart';
import '../domain/statement_query.dart';
import 'statement_identity_cubit.dart';
import 'statement_keys.dart';
import 'statement_list_config.dart';
import 'statement_list_cubit.dart';
import 'statement_header.dart';

class StatementPage extends StatelessWidget {
  const StatementPage({
    super.key,
    required this.partyId,
    this.currencyId,
    required this.access,
    required this.repository,
    required this.documents,
    required this.messages,
  });
  final int partyId;
  final int? currencyId;
  final AccessCubit access;
  final StatementRepository repository;
  final StatementDocumentsRepository documents;
  final FlashMessages messages;

  bool get allowed =>
      access.can(StatementAccess.read) &&
      access.state.snapshot?.isSuperAdmin == true;

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: access,
    builder: (context, state) {
      if (!access.can(StatementAccess.read)) {
        return FinanceAccessPage(titleKey: StatementKeys.title, access: access);
      }
      if (!allowed) {
        return const FinanceStatusPage(
          titleKey: StatementKeys.title,
          messageKey: StatementKeys.scopePending,
        );
      }
      return MultiBlocProvider(
        key: ValueKey((partyId, state.snapshot)),
        providers: [
          BlocProvider.value(value: access),
          BlocProvider(
            create: (_) =>
                StatementIdentityCubit(repository, partyId, () => allowed)
                  ..load(),
          ),
        ],
        child: BlocBuilder<StatementIdentityCubit, StatementIdentityState>(
          builder: (context, identity) => switch (identity) {
            StatementIdentityLoading() => const FinanceStatusPage(
              titleKey: StatementKeys.title,
              loading: true,
            ),
            StatementIdentityError(:final failure) => FinanceStatusPage(
              titleKey: StatementKeys.title,
              messageKey: failure.messageKey,
              onRetry: context.read<StatementIdentityCubit>().load,
            ),
            StatementIdentityReady(:final party, :final currencies) =>
              currencies.isEmpty
                  ? FinanceStatusPage(
                      titleKey: StatementKeys.title,
                      messageKey: StatementKeys.noCurrencies,
                      breadcrumb: StatementHeader(
                        party: party,
                        access: access,
                        onChanged: context.read<StatementIdentityCubit>().load,
                      ),
                    )
                  : CrudListScreen<
                      StatementMovement,
                      StatementQuery,
                      StatementListCubit,
                      PagedMutationKind
                    >(
                      config: statementListConfig(
                        () => StatementListCubit(
                          repository: repository,
                          documentsRepository: documents,
                          access: access,
                          party: party,
                          currencies: currencies,
                          initial: StatementQuery(
                            currencyId:
                                currencies.any((c) => c.id == currencyId)
                                ? currencyId!
                                : currencies.first.id,
                            period: StatementPeriod.thisMonth(DateTime.now()),
                          ),
                          messages: messages,
                        ),
                      ),
                    ),
          },
        ),
      );
    },
  );
}
