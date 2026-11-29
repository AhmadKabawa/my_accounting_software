import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/catalog/presentation/widgets/catalog_view_mode_migration.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/catalog/size_systems/groups/domain/usecase/size_groups_use_cases.dart';
import 'package:accounting_software/app/features/catalog/size_systems/presentation/routing/size_systems_routes.dart';
import 'package:accounting_software/app/features/catalog/size_systems/sizes/presentation/size_sizes_list_config.dart';
import 'package:accounting_software/app/features/catalog/size_systems/systems/domain/usecase/size_systems_use_cases.dart';

class SizesScreen extends StatefulWidget {
  const SizesScreen({
    super.key,
    required this.systemId,
    required this.groupId,
    this.labels,
  });

  final int systemId;
  final int groupId;
  final SizeRouteContext? labels;

  @override
  State<SizesScreen> createState() => _SizesScreenState();
}

class _SizesScreenState extends State<SizesScreen> {
  late Future<SizeRouteContext> _labelsFuture;

  @override
  void initState() {
    super.initState();
    _labelsFuture = _resolveLabels();
  }

  @override
  void didUpdateWidget(covariant SizesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.systemId != widget.systemId ||
        oldWidget.groupId != widget.groupId ||
        oldWidget.labels != widget.labels) {
      _labelsFuture = _resolveLabels();
    }
  }

  Future<SizeRouteContext> _resolveLabels() async {
    final supplied = widget.labels ?? const SizeRouteContext();
    final needsSystem = supplied.systemName?.isNotEmpty != true;
    final needsGroup = supplied.groupName?.isNotEmpty != true;
    final results = await Future.wait([
      if (needsSystem) sl<GetSizeSystemNameUseCase>()(widget.systemId),
      if (needsGroup) sl<GetSizeGroupNameUseCase>()(widget.groupId),
    ]);
    var index = 0;
    final systemName = needsSystem
        ? (results[index++]).fold<String?>((_) => null, (name) => name)
        : null;
    final groupName = needsGroup
        ? results[index].fold<String?>((_) => null, (name) => name)
        : null;
    return supplied.withFallback(
      systemName: systemName,
      groupName: groupName,
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<SizeRouteContext>(
    future: _labelsFuture,
    initialData: widget.labels ?? const SizeRouteContext(),
    builder: (context, snapshot) => CatalogViewModeMigration(
      oldScreenId: 'catalog.sizeGroupSizes',
      newScreenId: 'catalog.size_group_sizes',
      child: CrudListScreen(
        key: ValueKey('sizes-${widget.groupId}'),
        config: sizesListConfig(
          widget.systemId,
          widget.groupId,
          labels: snapshot.data ?? widget.labels,
        ),
      ),
    ),
  );
}
