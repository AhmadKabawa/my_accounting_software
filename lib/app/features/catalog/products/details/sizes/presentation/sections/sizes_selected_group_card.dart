import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_picker_field.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/domain/sizes_section_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/presentation/cubit/sizes_section_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/presentation/localization/sizes_keys.dart';

class SizesSelectedGroupCard extends StatefulWidget {
  const SizesSelectedGroupCard({
    super.key,
    required this.group,
    required this.state,
    required this.cubit,
    required this.readOnly,
  });

  final ProductSizeGroup group;
  final SizesSectionState state;
  final SizesSectionCubit cubit;
  final bool readOnly;

  @override
  State<SizesSelectedGroupCard> createState() => _SizesSelectedGroupCardState();
}

class _SizesSelectedGroupCardState extends State<SizesSelectedGroupCard> {
  List<CatalogLookup> _items(SizesSelectedGroupCard source) => [
    for (final size in source.state.sizes.where(
      (size) => size.groupId == source.group.id,
    ))
      CatalogLookup(
        id: size.id,
        name: size.name,
        code: size.code,
        parentId: size.groupId,
        sortOrder: size.sortOrder,
        isActive:
            source.group.isActive &&
            !source.state.variantSizeIds.contains(size.id) &&
            (size.isActive || source.state.selectedSizeIds.contains(size.id)),
      ),
  ];

  late final LookupPickerCubit _lookup = LookupPickerCubit.fromItems(
    kind: CatalogLookupKind.sizes,
    items: _items(widget),
    selectedIds: widget.state.selectedSizeIds,
  );

  @override
  void didUpdateWidget(covariant SizesSelectedGroupCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previous = _items(oldWidget);
    final next = _items(widget);
    if (!listEquals(previous, next)) _lookup.replaceLocalItems(next);
  }

  @override
  Widget build(BuildContext context) {
    final groupSizes = widget.state.sizes
        .where((size) => size.groupId == widget.group.id)
        .toList();
    final hasUsedSize = groupSizes.any(
      (size) => widget.state.variantSizeIds.contains(size.id),
    );
    final selectedSizes = widget.state.selectedSizeIds
        .intersection(groupSizes.map((size) => size.id).toSet())
        .toList(growable: false);

    return Card(
      child: Padding(
        padding: context.ui.padding.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hasUsedSize) ...[
              Padding(
                padding: context.ui.padding.horizontal(AppSpacing.sm),
                child: AppText(
                  ProductSizesKeys.usedGroup,
                  type: AppTextType.bodySmall,
                ),
              ),
              SizedBox(height: context.ui.spacing.xs),
            ],
            CheckboxListTile(
              value: widget.state.selectedGroupIds.contains(widget.group.id),
              onChanged:
                  widget.readOnly ||
                      (!widget.group.isActive &&
                          !widget.state.selectedGroupIds.contains(
                            widget.group.id,
                          )) ||
                      hasUsedSize
                  ? null
                  : (value) => widget.cubit.toggleGroup(
                      widget.group.id,
                      value ?? false,
                    ),
              title: AppText.raw(
                widget.group.name,
                type: AppTextType.titleSmall,
              ),
              subtitle: AppText.raw(
                widget.group.code,
                type: AppTextType.codeMono,
              ),
              controlAffinity: ListTileControlAffinity.leading,
            ),
            if (widget.state.selectedGroupIds.contains(widget.group.id)) ...[
              SizedBox(height: context.ui.spacing.sm),
              LookupPickerField(
                spec: LookupFieldSpecs.size,
                cubit: _lookup,
                value: selectedSizes,
                readOnly: widget.readOnly,
                enabled: !widget.readOnly,
                onChanged: (values) {
                  final groupIds = groupSizes.map((size) => size.id).toSet();
                  final next = widget.state.selectedSizeIds
                      .difference(groupIds)
                      .union(values.toSet());
                  for (final id in widget.state.selectedSizeIds.difference(
                    next,
                  )) {
                    widget.cubit.toggleSize(id, false);
                  }
                  for (final id in next.difference(
                    widget.state.selectedSizeIds,
                  )) {
                    widget.cubit.toggleSize(id, true);
                  }
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    unawaited(_lookup.close());
    super.dispose();
  }
}
