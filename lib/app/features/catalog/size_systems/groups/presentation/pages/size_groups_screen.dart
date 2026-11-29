import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/catalog/presentation/widgets/catalog_view_mode_migration.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/catalog/size_systems/groups/domain/usecase/size_groups_use_cases.dart';
import 'package:accounting_software/app/features/catalog/size_systems/groups/presentation/size_groups_list_config.dart';
import 'package:accounting_software/app/features/catalog/size_systems/presentation/routing/size_systems_routes.dart';
import 'package:accounting_software/app/features/catalog/size_systems/systems/domain/usecase/size_systems_use_cases.dart';

class SizeGroupsScreen extends StatefulWidget {
  const SizeGroupsScreen({super.key, required this.systemId, this.labels});

  final int systemId;
  final SizeRouteContext? labels;

  @override
  State<SizeGroupsScreen> createState() => _SizeGroupsScreenState();
}

class _SizeGroupsScreenState extends State<SizeGroupsScreen> {
  late Future<SizeRouteContext> _labelsFuture;

  @override
  void initState() {
    super.initState();
    _labelsFuture = _resolveLabels();
  }

  @override
  void didUpdateWidget(covariant SizeGroupsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.systemId != widget.systemId ||
        oldWidget.labels != widget.labels) {
      _labelsFuture = _resolveLabels();
    }
  }

  Future<SizeRouteContext> _resolveLabels() async {
    final supplied = widget.labels ?? const SizeRouteContext();
    if (supplied.systemName?.isNotEmpty == true) return supplied;
    final result = await sl<GetSizeSystemNameUseCase>()(widget.systemId);
    final fetched = result.fold<String?>((_) => null, (name) => name);
    return supplied.withFallback(systemName: fetched);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<SizeRouteContext>(
    future: _labelsFuture,
    initialData: widget.labels ?? const SizeRouteContext(),
    builder: (context, snapshot) => CatalogViewModeMigration(
      oldScreenId: 'catalog.sizeSystemGroups',
      newScreenId: 'catalog.size_groups',
      child: CrudListScreen(
        key: ValueKey('size-groups-${widget.systemId}'),
        config: sizeGroupsListConfig(
          widget.systemId,
          labels: snapshot.data ?? widget.labels,
        ),
      ),
    ),
  );
}
