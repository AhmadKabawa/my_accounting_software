import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_single_picker_field.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/domain/sizes_section_data.dart';

class SizesGroupPicker extends StatefulWidget {
  const SizesGroupPicker({
    super.key,
    required this.groups,
    required this.readOnly,
    required this.onSelected,
  });

  final List<ProductSizeGroup> groups;
  final bool readOnly;
  final ValueChanged<ProductSizeGroup> onSelected;

  @override
  State<SizesGroupPicker> createState() => _SizesGroupPickerState();
}

class _SizesGroupPickerState extends State<SizesGroupPicker> {
  List<CatalogLookup> _items(List<ProductSizeGroup> groups) => [
    for (final group in groups)
      CatalogLookup(
        id: group.id,
        name: group.name,
        code: group.code,
        isActive: group.isActive,
      ),
  ];

  late final LookupPickerCubit _lookup = LookupPickerCubit.fromItems(
    kind: CatalogLookupKind.sizeGroups,
    items: _items(widget.groups),
  );

  @override
  void didUpdateWidget(covariant SizesGroupPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previous = _items(oldWidget.groups);
    final next = _items(widget.groups);
    if (!listEquals(previous, next)) _lookup.replaceLocalItems(next);
  }

  @override
  Widget build(BuildContext context) => LookupSinglePickerField(
    spec: LookupFieldSpecs.sizeGroup,
    cubit: _lookup,
    selectedId: null,
    selectedName: null,
    readOnly: widget.readOnly,
    enabled: widget.groups.isNotEmpty,
    onChanged: (selected) {
      if (selected == null) return;
      for (final group in widget.groups) {
        if (group.id == selected.id) {
          widget.onSelected(group);
          return;
        }
      }
    },
  );

  @override
  void dispose() {
    unawaited(_lookup.close());
    super.dispose();
  }
}
