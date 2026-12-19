import 'package:flutter/material.dart';
import 'package:accounting_software/app/features/catalog/presentation/widgets/catalog_view_mode_migration.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/catalog/size_systems/systems/presentation/size_systems_list_config.dart';
import 'package:accounting_software/app/features/catalog/size_systems/presentation/routing/size_systems_routes.dart';

class SizeSystemsScreen extends StatelessWidget {
  const SizeSystemsScreen({super.key, this.labels});

  final SizeRouteContext? labels;

  @override
  Widget build(BuildContext context) => CatalogViewModeMigration(
    oldScreenId: 'catalog.sizeSystems',
    newScreenId: 'catalog.size_systems',
    child: CrudListScreen(config: sizeSystemsListConfig(labels: labels)),
  );
}
