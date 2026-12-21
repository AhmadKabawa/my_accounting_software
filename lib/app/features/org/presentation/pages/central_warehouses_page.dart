import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/org/presentation/org_list_cubits.dart';
import 'package:accounting_software/app/features/org/presentation/warehouses_list_config.dart';

class CentralWarehousesPage extends StatelessWidget {
  const CentralWarehousesPage({super.key});

  @override
  Widget build(BuildContext context) => CrudListScreen(
    config: warehousesListConfig(() => sl<CentralWarehousesCubit>()),
  );
}
