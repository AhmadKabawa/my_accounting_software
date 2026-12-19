import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/presentation/party_list_config.dart';
import 'package:accounting_software/app/features/parties/presentation/party_list_cubit.dart';

class PartyListPage extends StatelessWidget {
  const PartyListPage({
    super.key, required this.kind, this.createCubit,
  });
  final PartyKind kind;
  final PartyListCubit Function()? createCubit;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: CrudListScreen<
        PartyListRow, PartyQuery, PartyListCubit, PagedMutationKind
      >(
        config: partyListConfig(
          kind, createCubit ?? () => sl<PartyListCubit>(param1: kind),
        ),
      ),
    ),
  );
}
