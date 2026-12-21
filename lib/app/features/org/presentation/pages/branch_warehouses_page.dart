import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/org/domain/org_models.dart';
import 'package:accounting_software/app/features/org/presentation/org_access.dart';
import 'package:accounting_software/app/features/org/presentation/org_list_cubits.dart';
import 'package:accounting_software/app/features/org/presentation/warehouses_list_config.dart';

class BranchWarehousesPage extends StatelessWidget {
  const BranchWarehousesPage({
    super.key,
    required this.branch,
    this.suggestDamaged = false,
  });

  final Branch branch;
  final bool suggestDamaged;

  @override
  Widget build(BuildContext context) => CrudListScreen(
    config: warehousesListConfig(
      () => sl<WarehouseListCubit>(param1: branch),
      branch: branch,
      suggestDamaged: suggestDamaged,
      canAdd: OrgAccess(context.watch<AccessCubit>()).canWrite(branch.id),
    ),
  );
}
