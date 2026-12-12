import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_size_group_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/widgets/product_type_link_data_table.dart';

class ProductTypeSizeGroupsTable extends StatelessWidget {
  const ProductTypeSizeGroupsTable({
    super.key,
    required this.rows,
    required this.canManage,
    required this.processing,
    required this.onDefaultChanged,
    required this.onRemove,
    this.onBulkRemove,
  });

  final List<ProductTypeSizeGroupLink> rows;
  final bool canManage;
  final Set<String> processing;
  final ValueChanged2<ProductTypeSizeGroupLink, bool> onDefaultChanged;
  final ValueChanged<ProductTypeSizeGroupLink> onRemove;
  final Future<void> Function(Set<int>)? onBulkRemove;

  @override
  Widget build(BuildContext context) {
    final busy = processing.isNotEmpty;
    return ProductTypeLinkDataTable<ProductTypeSizeGroupLink>(
      columns: [
        DataTableColumn(
          labelKey: ProductTypesKeys.sizeGroups,
          sortKey: 'name',
          priority: DataTableColumnPriority.primary,
          flex: 2,
          cellBuilder: (_, item) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText.raw(item.sizeGroupName),
              Directionality(
                textDirection: TextDirection.ltr,
                child: AppText.raw(
                  item.sizeGroupCode,
                  type: AppTextType.labelSmall,
                ),
              ),
            ],
          ),
        ),
        DataTableColumn(
          labelKey: ProductTypesKeys.sizeSystem,
          sortKey: 'system',
          cellBuilder: (_, item) => item.sizeSystemName == null
              ? const AppText(CommonKeys.noValue)
              : AppText.raw(item.sizeSystemName!),
        ),
        DataTableColumn(
          labelKey: ProductTypesKeys.gender,
          sortKey: 'gender',
          cellBuilder: (_, item) => item.genderName == null
              ? const AppText(CommonKeys.noValue)
              : AppText.raw(item.genderName!),
        ),
        DataTableColumn(
          labelKey: ProductTypesKeys.isDefault,
          cellBuilder: (_, item) => canManage
              ? AppSwitch(
                  value: item.isDefault,
                  labelKey: ProductTypesKeys.isDefault,
                  onChanged: busy
                      ? null
                      : (value) => onDefaultChanged(item, value),
                  loading: processing.contains('size-group-${item.id}'),
                )
              : item.isDefault
              ? const AppBadge(
                  label: ProductTypesKeys.isDefault,
                  tone: AppBadgeTone.neutral,
                  size: AppBadgeSize.small,
                )
              : const AppText(ProductTypesKeys.notDefault),
        ),
        DataTableColumn(
          labelKey: ProductTypesKeys.sortOrder,
          sortKey: 'order',
          cellBuilder: (_, item) => AppText.raw(item.sortOrder.toString()),
        ),
      ],
      rows: rows,
      searchText: (item) =>
          '${item.sizeGroupName} ${item.sizeGroupCode} ${item.sizeSystemName ?? ''} ${item.genderName ?? ''}',
      compare: (a, b, key) => switch (key) {
        'name' => a.sizeGroupName.compareTo(b.sizeGroupName),
        'system' => (a.sizeSystemName ?? '').compareTo(b.sizeSystemName ?? ''),
        'gender' => (a.genderName ?? '').compareTo(b.genderName ?? ''),
        'order' => a.sortOrder.compareTo(b.sortOrder) != 0
            ? a.sortOrder.compareTo(b.sortOrder)
            : a.sizeGroupName.compareTo(b.sizeGroupName),
        _ => 0,
      },
      onBulkRemove: canManage && !busy && onBulkRemove != null
          ? (ids) => onBulkRemove!(ids.cast<int>().toSet())
          : null,
      rowId: (item) => item.id,
      rowActionsBuilder: canManage
          ? (context, item) => AppIconButton(
              AppIcons.close,
              tooltipKey: ProductTypesKeys.removeLink,
              onPressed: busy
                  ? null
                  : () => onRemove(item),
            )
          : null,
    );
  }
}

typedef ValueChanged2<A, B> = void Function(A first, B second);
